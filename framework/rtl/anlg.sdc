# Cruces de dominio del framework Analogizer: ajustes casi estaticos y primeras
# etapas de sincronizador. Las rutas entre clk y clk_vo (si son distintos) pasan
# por el doble buffer de linea (M10K con dos relojes) y por anlg_sync.
set_false_path -to [get_registers {*|anlg_sync:*|stage_1[*]}]
set_false_path -from [get_registers {*|anlg_config:*|cfg[*]}]
set_false_path -to [get_registers {*|analogizer_synch:*|stage_1[*]}]
