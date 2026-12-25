//------------------------------------------------------------------------------
// ps2_mouse.sv - Host PS/2 para un raton conectado al SNAC del Analogizer
//   MCLK = pin31, MDAT = bank0[5].  Colector abierto emulado: *_oe = 1 tira de
//   la linea a 0 y *_oe = 0 la suelta (la sube el pull-up del adaptador).
//   Inicializa el raton (reset, rueda IntelliMouse, envio de datos) y entrega
//   un pulso mouse_valid por cada paquete.
//
//   El raton comparte bank0 con el teclado y los mandos, y la direccion de ese
//   banco es unica.  Por eso:
//     * el host solo conduce las lineas durante la inicializacion (tx_busy);
//     * si no hay raton, abandona y las suelta (tres intentos);
//     * un raton conectado despues se anuncia con AA 00 y se inicializa solo.
//
// Autor: RndMnkIII
//------------------------------------------------------------------------------
`default_nettype none
`timescale 1ns/1ps

module ps2_mouse #(
    parameter integer CLK_HZ        = 48_000_000,
    parameter         ENABLE_WHEEL  = 1'b1,
    parameter integer INHIBIT_TICKS = CLK_HZ / 10_000,     // 100 us de peticion
    parameter integer FRAME_TICKS   = CLK_HZ / 6_000,      // 166 us sin flancos
    parameter integer FILTER_TICKS  = CLK_HZ / 1_000_000,  // 1 us de glitches
    parameter integer CLOCK_TICKS   = CLK_HZ / 50,         // 20 ms: reloj del raton
    parameter integer REPLY_TICKS   = CLK_HZ,              // 1 s: respuesta (BAT)
    parameter integer GAP_TICKS     = CLK_HZ / 40,         // 25 ms entre paquetes
    parameter integer GUARD_TICKS   = CLK_HZ / 5_000       // 200 us antes de un comando
)(
    input  wire              clk,
    input  wire              rst,

    input  wire              ps2_clk_i,    // nivel leido en el pin
    input  wire              ps2_dat_i,
    output reg               ps2_clk_oe,   // 1 = forzar a 0
    output reg               ps2_dat_oe,
    output wire              tx_busy,      // el host esta conduciendo las lineas

    output reg               init_done,    // raton presente y enviando datos
    output reg               has_wheel,
    output reg               mouse_valid,  // pulso por paquete
    output reg  [2:0]        btn,          // {central, derecho, izquierdo}
    output reg  signed [8:0] dx,           // + derecha
    output reg  signed [8:0] dy,           // + arriba
    output reg  signed [4:0] dz            // rueda
);
    //------------------------------------------------------------- entradas
    reg [1:0]  clk_sync = 2'b11, dat_sync = 2'b11;
    reg        clk_f = 1'b1, clk_d = 1'b1;
    reg [15:0] filt = 16'd0;

    always @(posedge clk) begin
        clk_sync <= {clk_sync[0], ps2_clk_i};
        dat_sync <= {dat_sync[0], ps2_dat_i};
        if (clk_sync[1] == clk_f)            filt <= 16'd0;
        else if (filt >= FILTER_TICKS[15:0]) begin clk_f <= clk_sync[1]; filt <= 16'd0; end
        else                                 filt <= filt + 16'd1;
        clk_d <= clk_f;
    end

    wire clk_fall = clk_d & ~clk_f;
    wire clk_edge = clk_d ^  clk_f;
    wire dat_s    = dat_sync[1];

    //------------------------------------------------------------- host -> raton
    localparam [1:0] TX_IDLE = 2'd0, TX_REQUEST = 2'd1, TX_BITS = 2'd2;

    reg [1:0]  tx_state = TX_IDLE;
    reg [8:0]  tx_bits;                  // {paridad impar, dato}
    reg [3:0]  tx_n;
    reg [26:0] tx_t;
    reg        tx_start;                 // pulso: enviar tx_byte
    reg [7:0]  tx_byte;
    reg        tx_ok, tx_fail;           // pulsos de final

    always @(posedge clk) begin
        tx_ok   <= 1'b0;
        tx_fail <= 1'b0;
        if (rst) begin
            tx_state   <= TX_IDLE;
            ps2_clk_oe <= 1'b0;
            ps2_dat_oe <= 1'b0;
        end else begin
            case (tx_state)
                TX_IDLE: if (tx_start) begin
                    tx_bits    <= {~(^tx_byte), tx_byte};
                    tx_t       <= 27'd0;
                    ps2_clk_oe <= 1'b1;              // inhibe: peticion de envio
                    tx_state   <= TX_REQUEST;
                end
                TX_REQUEST: begin
                    tx_t <= tx_t + 27'd1;
                    if (tx_t >= INHIBIT_TICKS[26:0]) begin
                        ps2_dat_oe <= 1'b1;          // bit de start
                        ps2_clk_oe <= 1'b0;          // el raton genera el reloj
                        tx_n       <= 4'd0;
                        tx_t       <= 27'd0;
                        tx_state   <= TX_BITS;
                    end
                end
                default: begin                       // TX_BITS
                    tx_t <= tx_t + 27'd1;
                    if (clk_fall) begin
                        tx_t <= 27'd0;
                        if (tx_n <= 4'd8) begin      // datos y paridad
                            ps2_dat_oe <= ~tx_bits[tx_n];
                            tx_n       <= tx_n + 4'd1;
                        end else if (tx_n == 4'd9) begin
                            ps2_dat_oe <= 1'b0;      // bit de stop
                            tx_n       <= 4'd10;
                        end else begin               // flanco del ACK
                            tx_ok    <= 1'b1;
                            tx_state <= TX_IDLE;
                        end
                    end else if (tx_t >= CLOCK_TICKS[26:0]) begin
                        ps2_dat_oe <= 1'b0;          // no hay raton
                        tx_fail    <= 1'b1;
                        tx_state   <= TX_IDLE;
                    end
                end
            endcase
        end
    end

    assign tx_busy = (tx_state == TX_REQUEST) | ps2_dat_oe;

    //------------------------------------------------------------- raton -> host
    reg [3:0]  rx_n = 4'd0;
    reg [8:0]  rx_sr;                    // {paridad, dato}
    reg [15:0] rx_wd;
    reg        rx_valid;
    reg [7:0]  rx_byte;

    always @(posedge clk) begin
        rx_valid <= 1'b0;
        if (rst || tx_state != TX_IDLE) begin
            rx_n <= 4'd0;
        end else if (clk_fall) begin
            rx_wd <= 16'd0;
            if (rx_n == 4'd0) begin
                if (!dat_s) rx_n <= 4'd1;            // start
            end else if (rx_n <= 4'd9) begin
                rx_sr <= {dat_s, rx_sr[8:1]};        // LSB primero
                rx_n  <= rx_n + 4'd1;
            end else begin                           // stop
                if (dat_s && ^rx_sr) begin rx_byte <= rx_sr[7:0]; rx_valid <= 1'b1; end
                rx_n <= 4'd0;
            end
        end else if (rx_n != 4'd0) begin
            rx_wd <= clk_edge ? 16'd0 : rx_wd + 16'd1;
            if (rx_wd >= FRAME_TICKS[15:0]) rx_n <= 4'd0;
        end
    end

    //------------------------------------------------------------- protocolo
    localparam [1:0] OP_SEND = 2'd0,     // enviar byte y esperar FA
                     OP_WAIT = 2'd1,     // esperar un byte concreto
                     OP_ID   = 2'd2,     // leer el identificador
                     OP_END  = 2'd3;

    function [9:0] step(input [3:0] pc);
        case (pc)
            4'd0:  step = {OP_SEND, 8'hFF};            // reset
            4'd1:  step = {OP_WAIT, 8'hAA};            // autotest correcto
            4'd2:  step = {OP_WAIT, 8'h00};
            4'd3:  step = ENABLE_WHEEL ? {OP_SEND, 8'hF3} : {OP_SEND, 8'hF4};
            4'd4:  step = ENABLE_WHEEL ? {OP_SEND, 8'hC8} : {OP_END, 8'h00};
            4'd5:  step = {OP_SEND, 8'hF3};
            4'd6:  step = {OP_SEND, 8'h64};
            4'd7:  step = {OP_SEND, 8'hF3};
            4'd8:  step = {OP_SEND, 8'h50};            // 200, 100, 80: rueda
            4'd9:  step = {OP_SEND, 8'hF2};
            4'd10: step = {OP_ID,   8'h00};
            4'd11: step = {OP_SEND, 8'hF3};            // 100 muestras/s
            4'd12: step = {OP_SEND, 8'h64};
            4'd13: step = {OP_SEND, 8'hF4};            // enviar datos
            default: step = {OP_END, 8'h00};
        endcase
    endfunction

    localparam [2:0] ST_STEP = 3'd0, ST_TX = 3'd1, ST_ACK = 3'd2, ST_REPLY = 3'd3,
                     ST_STREAM = 3'd4, ST_ABSENT = 3'd5;

    reg [2:0]  state;
    reg [3:0]  pc;
    reg [26:0] t;
    reg [1:0]  tries;                    // reintentos al arrancar
    reg        bat;                      // visto AA estando sin raton
    reg [1:0]  bidx;                     // byte del paquete
    reg [7:0]  b0, b1, b2;

    wire [9:0] instr = step(pc);
    wire [1:0] op    = instr[9:8];
    wire [7:0] arg   = instr[7:0];
    wire       last  = (bidx == 2'd3) || (bidx == 2'd2 && !has_wheel);
    wire [7:0] y_byte = has_wheel ? b2 : rx_byte;

    always @(posedge clk) begin
        tx_start    <= 1'b0;
        mouse_valid <= 1'b0;
        if (rst) begin
            state <= ST_STEP; pc <= 4'd0; t <= 27'd0; tries <= 2'd2;
            init_done <= 1'b0; has_wheel <= 1'b0; bat <= 1'b0; bidx <= 2'd0;
            btn <= 3'd0; dx <= 9'sd0; dy <= 9'sd0; dz <= 5'sd0;
        end else begin
            t <= t + 27'd1;
            case (state)
                ST_STEP: begin
                    case (op)
                        // la guarda deja al raton terminar su bit de stop
                        OP_SEND: if (t >= GUARD_TICKS[26:0]) begin
                            tx_byte <= arg; tx_start <= 1'b1; state <= ST_TX; t <= 27'd0;
                        end
                        OP_END:  begin state <= ST_STREAM; init_done <= 1'b1; bidx <= 2'd0; t <= 27'd0; end
                        default: begin state <= ST_REPLY; t <= 27'd0; end
                    endcase
                end

                ST_TX: begin
                    t <= 27'd0;
                    if (tx_ok)        state <= ST_ACK;
                    else if (tx_fail) state <= ST_ABSENT;
                end

                ST_ACK: begin
                    if (rx_valid && rx_byte == 8'hFA) begin
                        pc <= pc + 4'd1; state <= ST_STEP; t <= 27'd0;
                    end else if (rx_valid && rx_byte == 8'hFE) begin           // repetir
                        state <= ST_STEP; t <= 27'd0;
                    end
                    else if (t >= REPLY_TICKS[26:0]) begin state <= ST_ABSENT; t <= 27'd0; end
                end

                ST_REPLY: begin
                    if (rx_valid && (op == OP_ID || rx_byte == arg)) begin
                        if (op == OP_ID) has_wheel <= (rx_byte == 8'h03);
                        pc <= pc + 4'd1; state <= ST_STEP; t <= 27'd0;
                    end else if (t >= REPLY_TICKS[26:0]) begin state <= ST_ABSENT; t <= 27'd0; end
                end

                ST_STREAM: begin
                    if (rx_valid) begin
                        t <= 27'd0;
                        if (last) begin
                            btn <= b0[2:0];
                            dx  <= {b0[4], b1};
                            dy  <= {b0[5], y_byte};
                            dz  <= has_wheel ? {rx_byte[3], rx_byte[3:0]} : 5'sd0;
                            mouse_valid <= 1'b1;
                            bidx <= 2'd0;
                        end else if (bidx == 2'd0) begin
                            if (rx_byte[3]) begin b0 <= rx_byte; bidx <= 2'd1; end
                        end else if (bidx == 2'd1) begin
                            b1 <= rx_byte; bidx <= 2'd2;
                        end else begin
                            b2 <= rx_byte; bidx <= 2'd3;
                        end
                    end else if (bidx != 2'd0 && t >= GAP_TICKS[26:0]) begin
                        // paquete a medias: si es AA 00 es un raton recien conectado
                        bidx <= 2'd0;
                        if (bidx == 2'd2 && b0 == 8'hAA && b1 == 8'h00) begin
                            pc <= 4'd0; state <= ST_STEP; init_done <= 1'b0;
                        end
                    end
                end

                default: begin                                  // ST_ABSENT
                    init_done <= 1'b0;
                    if (rx_valid) begin
                        t   <= 27'd0;
                        bat <= (rx_byte == 8'hAA);
                        if (bat && rx_byte == 8'h00) begin
                            pc <= 4'd0; state <= ST_STEP; bat <= 1'b0;
                        end
                    end else if (tries != 2'd0 && t >= REPLY_TICKS[26:0]) begin
                        tries <= tries - 2'd1;
                        pc <= 4'd0; state <= ST_STEP;
                    end
                end
            endcase
        end
    end
endmodule
`default_nettype wire
