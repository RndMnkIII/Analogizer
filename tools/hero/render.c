// Isometric pixel-art renderer: signed-distance-field scene, one sample per pixel, tone ramps per
// material, hard shadows, contact occlusion.  Writes raw buffers for the post pass (outlines, sprite).
//   gcc -O3 -march=native -ffast-math -fopenmp -DDIV=1 -o render render.c -lm && ./render out.bin
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#ifndef DIV
#define DIV 1
#endif
#define BASEW 480
#define BASEH 384
static const int W = BASEW / DIV, H = BASEH / DIV;
static const double K = 0.80 / DIV;                 // pixels per millimetre
static const double YOFF = -2.0;                    // vertical shift of the scene, in pixels (base resolution)

typedef struct { double x, y, z; } V;
static inline V v3(double x, double y, double z) { V r = {x, y, z}; return r; }
static inline V add(V a, V b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, double s) { return v3(a.x * s, a.y * s, a.z * s); }
static inline double dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline double len(V a) { return sqrt(dot(a, a)); }
static inline V nrm(V a) { return mul(a, 1.0 / len(a)); }
static inline V cross(V a, V b) { return v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static inline double clampd(double x, double a, double b) { return x < a ? a : (x > b ? b : x); }
static inline double mx(double a, double b) { return a > b ? a : b; }
static inline double mn(double a, double b) { return a < b ? a : b; }
static inline V rotY(V p, double a) { double c = cos(a), s = sin(a); return v3(c * p.x + s * p.z, p.y, -s * p.x + c * p.z); }
static inline V rotX(V p, double a) { double c = cos(a), s = sin(a); return v3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }

// ------------------------------------------------------------------ transforms
typedef struct { V pos; double yaw, pitch, sc, cy, sy, cp, sp; } Xf;
static Xf mkxf(V pos, double yaw_deg, double pitch_deg, double sc) {
    Xf t; t.pos = pos; t.yaw = yaw_deg * M_PI / 180; t.pitch = pitch_deg * M_PI / 180; t.sc = sc;
    t.cy = cos(t.yaw); t.sy = sin(t.yaw); t.cp = cos(t.pitch); t.sp = sin(t.pitch); return t;
}
static inline V loc(V p, const Xf *t) {              // world -> local
    V q = sub(p, t->pos);
    q = v3(t->cy * q.x - t->sy * q.z, q.y, t->sy * q.x + t->cy * q.z);       // rotY(-yaw)
    q = v3(q.x, t->cp * q.y + t->sp * q.z, -t->sp * q.y + t->cp * q.z);      // rotX(-pitch)
    return mul(q, 1.0 / t->sc);
}
static V wld(V l, const Xf *t) {                     // local -> world
    V q = mul(l, t->sc);
    q = v3(q.x, t->cp * q.y - t->sp * q.z, t->sp * q.y + t->cp * q.z);
    q = v3(t->cy * q.x + t->sy * q.z, q.y, -t->sy * q.x + t->cy * q.z);
    return add(q, t->pos);
}

// ------------------------------------------------------------------ distance functions
static inline double sdBox(V p, V b) {
    V q = v3(fabs(p.x) - b.x, fabs(p.y) - b.y, fabs(p.z) - b.z);
    return len(v3(mx(q.x, 0), mx(q.y, 0), mx(q.z, 0))) + mn(mx(q.x, mx(q.y, q.z)), 0);
}
static inline double sdRBox(V p, V b, double r) { return sdBox(p, v3(b.x - r, b.y - r, b.z - r)) - r; }
static inline double sdCylY(V p, double h, double r) {          // axis Y, half length h
    double dx = hypot(p.x, p.z) - r, dy = fabs(p.y) - h;
    return mn(mx(dx, dy), 0) + hypot(mx(dx, 0), mx(dy, 0));
}
static inline double sdRCylY(V p, double h, double r, double rr) { return sdCylY(p, h - rr, r - rr) - rr; }
static inline double sdCylZ(V p, double h, double r) {          // axis Z
    double dx = hypot(p.x, p.y) - r, dz = fabs(p.z) - h;
    return mn(mx(dx, dz), 0) + hypot(mx(dx, 0), mx(dz, 0));
}
static inline double sdRCylZ(V p, double h, double r, double rr) { return sdCylZ(p, h - rr, r - rr) - rr; }
static inline double sdCap(V p, V a, V b, double r) {
    V pa = sub(p, a), ba = sub(b, a);
    double h = clampd(dot(pa, ba) / dot(ba, ba), 0, 1);
    return len(sub(pa, mul(ba, h))) - r;
}
static inline double sdRRz(V p, double hx, double hy, double r, double hz) {   // rounded rect in XY, extruded in Z
    double dx = fabs(p.x) - (hx - r), dy = fabs(p.y) - (hy - r);
    double d2 = hypot(mx(dx, 0), mx(dy, 0)) + mn(mx(dx, dy), 0) - r;
    double dz = fabs(p.z) - hz;
    return mn(mx(d2, dz), 0) + hypot(mx(d2, 0), mx(dz, 0));
}
static inline double sdEll(V p, V r) {
    double k0 = len(v3(p.x / r.x, p.y / r.y, p.z / r.z));
    double k1 = len(v3(p.x / (r.x * r.x), p.y / (r.y * r.y), p.z / (r.z * r.z)));
    return k0 * (k0 - 1.0) / k1;
}
static inline double sdHexZ(V p, double r, double hz) {         // hexagon in XY, extruded in Z
    const double kx = -0.866025404, ky = 0.5, kz = 0.577350269;
    double px = fabs(p.x), py = fabs(p.y);
    double dd = mn(kx * px + ky * py, 0.0) * 2.0;
    px -= dd * kx; py -= dd * ky;
    px -= clampd(px, -kz * r, kz * r); py -= r;
    double d2 = hypot(px, py) * (py >= 0 ? 1 : -1);
    double dz = fabs(p.z) - hz;
    return mn(mx(d2, dz), 0) + hypot(mx(d2, 0), mx(dz, 0));
}
static inline double smin(double a, double b, double k) { double h = mx(k - fabs(a - b), 0) / k; return mn(a, b) - h * h * k * 0.25; }

// ------------------------------------------------------------------ materials
enum { G_NONE = 0, G_DESK, G_MAT, G_PVM, G_POCKET, G_CAP, G_STAND, G_PAD, G_ADAPT, G_CABLE, G_HANDLE };
enum { M_DESK, M_MAT, M_MATLINE, M_PVM, M_BEZEL, M_PANEL, M_KNOB, M_GREYBTN, M_TALLY, M_BLACK, M_ORANGE,
       M_BEZELDARK, M_YELLOW, M_YTEXT, M_METAL, M_BLUE, M_PURPLE, M_BRAID, M_PAD, M_PADDARK, M_DPAD,
       M_RED, M_YEL, M_BLU, M_GRN, M_LED, M_GLASS, M_NMAT };
#define C(h) {((h) >> 16) & 255, ((h) >> 8) & 255, (h) & 255}
static const uint8_t RAMP[M_NMAT][5][3] = {
    /* DESK     */ {C(0x0d121c), C(0x172030), C(0x232f45), C(0x33425f), C(0x566a90)},
    /* MAT      */ {C(0x0f4344), C(0x185f5e), C(0x227c76), C(0x2f9a8d), C(0x6fcdb8)},
    /* MATLINE  */ {C(0x4f9390), C(0x78bdb4), C(0xa3dccd), C(0xd2f5e8), C(0xffffff)},
    /* PVM      */ {C(0x0e1015), C(0x1a1d24), C(0x292d36), C(0x3b404c), C(0x5a6272)},
    /* BEZEL    */ {C(0x12141a), C(0x21242d), C(0x333743), C(0x484e5c), C(0x6e778a)},
    /* PANEL    */ {C(0x1a1c21), C(0x262930), C(0x343841), C(0x464b57), C(0x666d7d)},
    /* KNOB     */ {C(0x040405), C(0x0c0d0f), C(0x191b1f), C(0x2a2d33), C(0x5a606b)},
    /* GREYBTN  */ {C(0x383c45), C(0x585d68), C(0x838995), C(0xaeb4bf), C(0xe3e7ee)},
    /* TALLY    */ {C(0x8f9bb0), C(0xb4c0d4), C(0xd5e0f2), C(0xeaf1fb), C(0xffffff)},
    /* BLACK    */ {C(0x050506), C(0x0b0c0e), C(0x16181b), C(0x24272c), C(0x484d57)},
    /* ORANGE   */ {C(0x6e3a08), C(0xb36d0e), C(0xe99c1c), C(0xf9b83a), C(0xffe69a)},
    /* BEZELDK  */ {C(0x0b0c10), C(0x16171c), C(0x22242b), C(0x30333c), C(0x4c515e)},
    /* YELLOW   */ {C(0x7a5200), C(0xc08a00), C(0xf2b800), C(0xffd21f), C(0xfff2a6)},
    /* YTEXT    */ {C(0x4a3000), C(0x7e5600), C(0xa87600), C(0xc48c00), C(0xe0a400)},
    /* METAL    */ {C(0x4a505c), C(0x7a818f), C(0xa9b0bd), C(0xd4d9e2), C(0xffffff)},
    /* BLUE     */ {C(0x0f1f6a), C(0x1c3aa8), C(0x2f5fe8), C(0x5b86ff), C(0xbad0ff)},
    /* PURPLE   */ {C(0x220f4a), C(0x381a82), C(0x5b2fd1), C(0x7d4ff2), C(0xbba0ff)},
    /* BRAID    */ {C(0x1a1b1f), C(0x2a2c32), C(0x3d4048), C(0x575b66), C(0x8b909c)},
    /* PAD      */ {C(0x70747f), C(0x9a9ea9), C(0xc4c8d0), C(0xe3e6eb), C(0xffffff)},
    /* PADDARK  */ {C(0x4d505c), C(0x6c707d), C(0x8c909c), C(0xa9adb8), C(0xd3d6de)},
    /* DPAD     */ {C(0x0f1013), C(0x1a1c21), C(0x292c33), C(0x3a3e47), C(0x666c79)},
    /* RED      */ {C(0x5a0f0f), C(0x9a1d1d), C(0xd93030), C(0xff5a4a), C(0xffb8ac)},
    /* YEL      */ {C(0x6a4a00), C(0xb08400), C(0xe8b800), C(0xffd84a), C(0xfff3a0)},
    /* BLU      */ {C(0x10205a), C(0x1c3a9a), C(0x2f5fe0), C(0x5b8cff), C(0xb4ccff)},
    /* GRN      */ {C(0x0c3a1c), C(0x16672f), C(0x27a04a), C(0x4ed07a), C(0xb6f5ca)},
    /* LED      */ {C(0x1b7a52), C(0x2fb877), C(0x3ddc97), C(0x7af0bd), C(0xd8ffee)},
    /* GLASS    */ {C(0x000000), C(0x000000), C(0x000000), C(0x000000), C(0x000000)},
};
static const int GLOSS[M_NMAT] = {0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0};

// ------------------------------------------------------------------ scene state
typedef struct { double d; int mat, grp; V lp; } Hit;
static __thread Hit best;
#define UPD(dd, m, g, lpv) do { double _d = (dd); if (_d < best.d) { best.d = _d; best.mat = (m); best.grp = (g); best.lp = (lpv); } } while (0)

static Xf XF_PVM, XF_ST, XF_PK, XF_PAD, XF_AD;
typedef struct { V a, b; double r; int mat; } Seg;
static Seg segs[600]; static int nseg = 0;

static void bez(V p0, V p1, V p2, V p3, int n, double r, int mat) {
    V prev = p0;
    for (int i = 1; i <= n; i++) {
        double t = (double)i / n, u = 1 - t;
        V p = add(add(mul(p0, u * u * u), mul(p1, 3 * u * u * t)), add(mul(p2, 3 * u * t * t), mul(p3, t * t * t)));
        segs[nseg++] = (Seg){prev, p, r, mat};
        prev = p;
    }
}

static double map(V p) {
    best.d = 1e9;
    // ---- desk and cutting mat
    UPD(sdRBox(sub(p, v3(0, -10, 0)), v3(216, 7, 163), 3), M_DESK, G_DESK, p);
    UPD(sdRBox(sub(p, v3(0, -1.5, 0)), v3(204, 1.5, 150), 1.0), M_MAT, G_MAT, p);

    // ---- professional CRT monitor
    {
        V q = loc(p, &XF_PVM);
        if (len(sub(q, v3(0, 125, 0))) - 235 < best.d) {
            double body = sdRBox(sub(q, v3(0, 122.5, -8)), v3(122, 117.5, 92), 5);
            double frame = sdRBox(sub(q, v3(0, 122.5, 88)), v3(123.5, 119, 12), 5);
            double sh = mn(body, frame);
            int m = frame < body ? M_BEZEL : M_PVM;
            sh = mx(sh, -sdRRz(sub(q, v3(0, 138, 100)), 100, 77, 15, 42));          // opening for the glass
            sh = mx(sh, -sdRBox(sub(q, v3(0, 35, 104)), v3(116, 25, 12), 2));        // recessed lower panel
            UPD(sh, m, G_PVM, q);
            double gl = mx(sdEll(sub(q, v3(0, 138, 33)), v3(330, 250, 54)), sdRRz(sub(q, v3(0, 138, 74)), 98, 75, 14, 40));
            UPD(gl, M_GLASS, G_PVM, q);
            UPD(sdRBox(sub(q, v3(0, 228, 101.5)), v3(12, 8.5, 1.5), 0.6), M_TALLY, G_PVM, q);
            for (int i = 0; i < 5; i++) {
                V c = v3(-30 + 22 * i, 32, 98), l = sub(q, c);
                UPD(sdRCylZ(l, 6, 8, 1.0), M_KNOB, G_PVM, v3(l.x, l.y, l.z + 100.0 * (i + 1)));
            }
            for (int r = 0; r < 2; r++) for (int c = 0; c < 2; c++)
                UPD(sdRBox(sub(q, v3(-100 + 20 * c, 44 - 22 * r, 94.5)), v3(7, 5, 3), 1), M_GREYBTN, G_PVM, q);
            UPD(sdRBox(sub(q, v3(94, 32, 93.5)), v3(18, 21, 1.5), 1), M_BEZEL, G_PVM, q);
            UPD(sdRBox(sub(q, v3(100, 30, 97.5)), v3(9, 8, 4.5), 1.5), M_GREYBTN, G_PVM, q);
            UPD(sdRBox(sub(q, v3(80, 38, 94.5)), v3(2.2, 2.2, 2), 0.5), M_LED, G_PVM, q);
            for (int s = -1; s <= 1; s += 2) {                                         // carrying handles
                V A = v3(s * 124, 62, 96), B = v3(s * 138, 62, 111), Cc = v3(s * 138, 8, 111), D = v3(s * 124, 8, 96);
                double d = mn(sdCap(q, A, B, 2.6), mn(sdCap(q, B, Cc, 2.6), sdCap(q, Cc, D, 2.6)));
                UPD(d, M_BLACK, G_HANDLE, q);
            }
            for (int sx = -1; sx <= 1; sx += 2) for (int sz = -1; sz <= 1; sz += 2)
                UPD(sdRBox(sub(q, v3(sx * 92, 2.5, sz > 0 ? 55 : -70)), v3(18, 2.5, 16), 1), M_BLACK, G_PVM, q);
        }
    }

    // ---- stand, handheld, Analogizer case
    {
        V qs = loc(p, &XF_ST);
        UPD(sdRBox(sub(qs, v3(0, 3.5, 4)), v3(48, 3.5, 46), 2) * XF_ST.sc, M_PURPLE, G_STAND, qs);
        V qp = loc(p, &XF_PK);
        double sc = XF_PK.sc;
        if (len(sub(qp, v3(0, 100, 0))) - 135 < best.d / sc) {
            // body with rounded corners
            UPD(sdRBox(sub(qp, v3(0, 74, 0)), v3(37, 74, 9.5), 6) * sc, M_ORANGE, G_POCKET, qp);
            // d-pad (raised cross)
            V dc = sub(qp, v3(-19.5, 50, 10.6));
            UPD(mn(sdRBox(dc, v3(11.5, 4, 1.4), 1.2), sdRBox(dc, v3(4, 11.5, 1.4), 1.2)) * sc, M_ORANGE, G_POCKET, qp);
            // A B X Y
            const double bo[4][2] = {{0, 10.5}, {-10.5, 0}, {10.5, 0}, {0, -10.5}};
            for (int i = 0; i < 4; i++) {
                V l = sub(qp, v3(20 + bo[i][0], 50 + bo[i][1], 10.6));
                UPD(sdRCylZ(l, 1.4, 5.3, 1.0) * sc, M_ORANGE, G_POCKET, qp);
            }
            for (int i = 0; i < 3; i++) {
                V l = sub(qp, v3(-9 + 9 * i, 16, 9.8));
                UPD(sdRCylZ(l, 0.8, 2.6, 0.6) * sc, M_ORANGE, G_POCKET, qp);
            }
            UPD(sdRBox(sub(qp, v3(37.6, 125, -2)), v3(1.2, 6, 3), 0.6) * sc, M_ORANGE, G_POCKET, qp);   // side button
            // purple cradle: back plate with a hexagonal window, and the two corner brackets
            double plate = sdRBox(sub(qp, v3(0, 42, -14)), v3(30, 78, 3.5), 1.5);
            plate = mx(plate, -sdHexZ(sub(qp, v3(0, -15, -14)), 14, 6));
            UPD(plate * sc, M_PURPLE, G_STAND, qp);
            for (int s = -1; s <= 1; s += 2) {
                UPD(sdRBox(sub(qp, v3(s * 30.5, 10, 4)), v3(10.5, 11, 13), 2.5) * sc, M_PURPLE, G_STAND, qp);
                UPD(sdRBox(sub(qp, v3(s * 29.5, 14.5, 12.4)), v3(11.5, 10, 3.2), 1.6) * sc, M_PURPLE, G_STAND, qp);
            }
            // Analogizer case: bar and ears
            UPD(sdRBox(sub(qp, v3(0, 151.5, 3)), v3(40, 11.5, 10.5), 2.5) * sc, M_YELLOW, G_CAP, qp);
            for (int s = -1; s <= 1; s += 2)
                UPD(sdRBox(sub(qp, v3(s * 36.5, 143, 2.5)), v3(4.5, 22, 11.5), 2) * sc, M_YELLOW, G_CAP, qp);
            // VGA: female shell, standoffs, male plug and cable boot
            UPD(sdRBox(sub(qp, v3(-8, 162.4, 0)), v3(17, 1.2, 6.4), 0.8) * sc, M_METAL, G_CAP, qp);
            UPD(sdRBox(sub(qp, v3(-8, 163.2, 0)), v3(12.5, 0.8, 3.6), 0.4) * sc, M_BLUE, G_CAP, qp);
            for (int s = -1; s <= 1; s += 2) {
                UPD(sdCylY(sub(qp, v3(-8 + s * 24.5, 164, 0)), 2, 3) * sc, M_METAL, G_CAP, qp);
                UPD(sdRCylY(sub(qp, v3(-8 + s * 24.5, 171, 0)), 6, 3.0, 0.8) * sc, M_METAL, G_CAP, qp);
            }
            UPD(sdRBox(sub(qp, v3(-8, 173, 0)), v3(21, 9.5, 8.5), 3.2) * sc, M_BLUE, G_CAP, qp);
            UPD(sdRBox(sub(qp, v3(-8, 187, 0)), v3(8.5, 5, 5.5), 2.2) * sc, M_BLACK, G_CAP, qp);
            // USB 3: receptacle and plug
            UPD(sdRBox(sub(qp, v3(26, 162.4, 0)), v3(8, 1.2, 3.6), 0.6) * sc, M_METAL, G_CAP, qp);
            UPD(sdRBox(sub(qp, v3(26, 163.1, 0)), v3(5.6, 0.8, 2.0), 0.3) * sc, M_BLUE, G_CAP, qp);
            UPD(sdRBox(sub(qp, v3(26, 172, 0)), v3(7.5, 9, 4.4), 1.4) * sc, M_BLACK, G_CAP, qp);
            UPD(sdRBox(sub(qp, v3(26, 183, 0)), v3(4.2, 3, 3.2), 1.2) * sc, M_BLACK, G_CAP, qp);
        }
    }

    // ---- SNES-style pad
    {
        V q = loc(p, &XF_PAD);
        if (len(sub(q, v3(0, 10, 0))) - 100 < best.d) {
            double l1 = sdRCylY(sub(q, v3(-46, 10, 0)), 9, 31, 3.5);
            double l2 = sdRCylY(sub(q, v3(46, 10, 0)), 9, 31, 3.5);
            double mid = sdRBox(sub(q, v3(0, 10, 0)), v3(46, 9, 25), 3.5);
            UPD(smin(smin(l1, l2, 14), mid, 8), M_PAD, G_PAD, q);
            V dc = sub(q, v3(-46, 19.6, 0));
            UPD(mn(sdRBox(dc, v3(14.5, 2.3, 4.6), 1.4), sdRBox(dc, v3(4.6, 2.3, 14.5), 1.4)), M_DPAD, G_PAD, q);
            const double bo[4][2] = {{11, 0}, {0, 11}, {0, -11}, {-11, 0}};
            const int bm[4] = {M_RED, M_YEL, M_BLU, M_GRN};
            for (int i = 0; i < 4; i++) {
                V l = sub(q, v3(46 + bo[i][0], 20.6, bo[i][1]));
                UPD(sdRCylY(l, 2.2, 6.2, 1.4), bm[i], G_PAD, q);
            }
        }
    }

    // ---- SNAC adapter
    {
        V q = loc(p, &XF_AD);
        if (len(sub(q, v3(0, 9, 0))) - 45 < best.d) {
            UPD(sdRBox(sub(q, v3(0, 9, 0)), v3(25, 9, 14), 2.2), M_PAD, G_ADAPT, q);
            UPD(sdRBox(sub(q, v3(-16, 16, 5)), v3(2, 1, 2), 0.4), M_LED, G_ADAPT, q);
        }
    }

    // ---- cables (one group)
    for (int i = 0; i < nseg; i++) {
        const Seg *s = &segs[i];
        V mid = mul(add(s->a, s->b), 0.5);
        double rad = len(sub(s->b, s->a)) * 0.5 + s->r;
        if (len(sub(p, mid)) - rad > best.d) continue;
        UPD(sdCap(p, s->a, s->b, s->r), s->mat, G_CABLE, p);
    }
    return best.d;
}

static V normal_at(V p) {
    const double e = 0.35;
    double a = map(v3(p.x + e, p.y, p.z)), b = map(v3(p.x - e, p.y, p.z));
    double c = map(v3(p.x, p.y + e, p.z)), d = map(v3(p.x, p.y - e, p.z));
    double f = map(v3(p.x, p.y, p.z + e)), g = map(v3(p.x, p.y, p.z - e));
    return nrm(v3(a - b, c - d, f - g));
}

// ------------------------------------------------------------------ pixel font and the game picture
static const char *FONT[9][5] = {
    {"0110", "1001", "1111", "1001", "1001"},   // A
    {"1001", "1101", "1011", "1001", "1001"},   // N
    {"1000", "1000", "1000", "1000", "1111"},   // L
    {"0110", "1001", "1001", "1001", "0110"},   // O
    {"0111", "1000", "1011", "1001", "0111"},   // G
    {"111", "010", "010", "010", "111"},        // I
    {"1111", "0001", "0110", "1000", "1111"},   // Z
    {"1111", "1000", "1110", "1000", "1111"},   // E
    {"1110", "1001", "1110", "1010", "1001"},   // R
};
static const int WORD[10] = {0, 1, 0, 2, 3, 4, 5, 6, 7, 8};   // A N A L O G I Z E R
#define TXTW 64
static unsigned char TXT[5][TXTW]; static int TXTCOLS = 0;
static void build_text(void) {
    int x = 0;
    for (int i = 0; i < 10; i++) {
        int w = (int)strlen(FONT[WORD[i]][0]);
        for (int r = 0; r < 5; r++) for (int c = 0; c < w; c++) TXT[r][x + c] = FONT[WORD[i]][r][c] == '1';
        x += w + 1;
    }
    TXTCOLS = x - 1;
}

static void game(double u, double v, int tiny, double *c) {
    static const double sky[5][3] = {{42, 120, 220}, {58, 138, 230}, {88, 162, 238}, {125, 188, 246}, {164, 214, 255}};
    int b = (int)(v / 0.62 * 5); if (b > 4) b = 4; if (b < 0) b = 0;
    c[0] = sky[b][0]; c[1] = sky[b][1]; c[2] = sky[b][2];
    double asp = 4.0 / 3.0;
    static const double cl[3][3] = {{0.20, 0.17, 0.060}, {0.66, 0.26, 0.075}, {0.90, 0.09, 0.045}};
    for (int i = 0; i < 3; i++) {
        double cu = cl[i][0], cv = cl[i][1], r = cl[i][2];
        static const double pf[5][3] = {{-1.6, 0.35, 0.65}, {-0.8, 0.0, 0.95}, {0.1, -0.25, 1.1}, {1.0, 0.05, 0.9}, {1.7, 0.35, 0.6}};
        for (int k = 0; k < 5; k++) {
            double du = (u - (cu + pf[k][0] * r / asp * 1.0)) * asp, dv = v - (cv + pf[k][1] * r);
            if (du * du + dv * dv < pf[k][2] * pf[k][2] * r * r) {
                int low = v > cv + 0.5 * r;
                c[0] = low ? 207 : 255; c[1] = low ? 227 : 255; c[2] = low ? 251 : 255;
            }
        }
    }
    double m = 0.50 + 0.07 * sin(u * 9 + 1) + 0.03 * sin(u * 23);
    if (v > m) {
        int chk = ((int)(u * (tiny ? 40 : 90)) + (int)(v * (tiny ? 30 : 68))) & 1;
        c[0] = chk ? 63 : 74; c[1] = chk ? 149 : 163; c[2] = chk ? 168 : 179;
    }
    double hh = 0.63 + 0.05 * sin(u * 7 + 2) + 0.025 * sin(u * 17);
    if (v > hh) {
        int k = ((int)(u * (tiny ? 30 : 70)) + (int)(v * (tiny ? 22 : 52))) & 1;
        c[0] = k ? 53 : 42; c[1] = k ? 176 : 150; c[2] = k ? 74 : 61;
        if (v < hh + 0.015) { c[0] = 123; c[1] = 224; c[2] = 122; }
    }
    if (v > 0.80) {
        if (v < 0.84) { int s = (int)(u * (tiny ? 40 : 90)) & 1; c[0] = s ? 88 : 63; c[1] = s ? 208 : 180; c[2] = s ? 90 : 74; }
        else {
            int t = (int)(u * (tiny ? 12 : 24)) + (int)((v - 0.84) * (tiny ? 12 : 24));
            if (t & 1) { c[0] = 215; c[1] = 127; c[2] = 44; } else { c[0] = 184; c[1] = 96; c[2] = 30; }
        }
    }
    static const double coin[5][2] = {{0.52, 0.55}, {0.60, 0.50}, {0.68, 0.47}, {0.76, 0.50}, {0.84, 0.55}};
    for (int i = 0; i < 5; i++) {
        double du = (u - coin[i][0]) * asp, dv = v - coin[i][1];
        double rr = tiny ? 0.035 : 0.03;
        if (du * du + dv * dv < rr * rr) { c[0] = 255; c[1] = 210; c[2] = 58; }
    }
}


static void menu(double u, double v, double *c) {          // openFPGA-style core menu, generic and unbranded
    static const char *LN[8] = {
        "XXXXXXXXX.XXXXX", "XXXXXXX.XXXXXX", "XXXXXXXXXXX.XXXXXXXXXXX", "XXXXXXXXXXX.XXXXXXXXXXX",
        "XXX.XXXXXX", "XXXXXXXX.XXXXXXXXXX.XX", "XXXXXXXXXX.XXXXXXXXXXXXXX", "XXXXXXXX.XXXXXX"};
    c[0] = 44; c[1] = 46; c[2] = 52;
    double rf = (v - 0.07) / 0.115;
    int row = (int)floor(rf);
    double rv = rf - row;
    if (row < 0 || row > 7 || rv < 0.20 || rv > 0.80) return;
    int cell = (int)floor((u - 0.14) * 50.0);
    int txt = cell >= 0 && cell < (int)strlen(LN[row]) && LN[row][cell] == 'X';
    if (row == 4) {                                          // highlighted row: light pill with dark text
        if (u > 0.09 && u < 0.95) { c[0] = 240; c[1] = 240; c[2] = 234; }
        if (txt) { c[0] = 44; c[1] = 46; c[2] = 52; }
        if (hypot((u - 0.87) * 1.4, (rv - 0.5) * 0.6) < 0.075) { c[0] = 48; c[1] = 50; c[2] = 56; }
        return;
    }
    if (txt) { c[0] = 226; c[1] = 228; c[2] = 232; }
    if ((row == 1 || row == 2) && hypot((u - 0.88) * 1.4, (rv - 0.5) * 0.6) < 0.07) { c[0] = 226; c[1] = 228; c[2] = 232; }
}

// ------------------------------------------------------------------ texturing
typedef struct { int mat; int emis; double rgb[3]; } Tex;

static int line(double u, double spacing, double w) {
    double f = fmod(u + 100000.0, spacing);
    return mn(f, spacing - f) < w * 0.5;
}

static Tex resolve(const Hit *h, V p, V n, int px, int py) {
    Tex t; t.mat = h->mat; t.emis = 0; t.rgb[0] = t.rgb[1] = t.rgb[2] = 0;
    V l = h->lp;
    switch (h->grp) {
    case G_MAT:
        if (h->mat == M_MAT && n.y > 0.9) {
            if (line(p.x, 12, 1.3) || line(p.z, 12, 1.3) || line(p.x, 60, 2.4) || line(p.z, 60, 2.4)) t.mat = M_MATLINE;
        }
        break;
    case G_PVM: {
        if (h->mat == M_GLASS) {
            double gx = l.x, gy = l.y - 138;
            t.emis = 1;
            if (fabs(gx) > 91 || fabs(gy) > 69) { t.rgb[0] = t.rgb[1] = t.rgb[2] = 6; break; }
            double u = (gx + 91) / 182, v = (69 - gy) / 138;
            game(u, v, 0, t.rgb);
            if (py % 3 == 2) for (int i = 0; i < 3; i++) t.rgb[i] *= 0.80;
            double rr = hypot(gx / 91, gy / 69);
            double dark = clampd((rr - 1.0) * 0.4, 0, 0.30);
            for (int i = 0; i < 3; i++) t.rgb[i] *= 1 - dark;
            double g = (gx / 91) * 0.55 + (-gy / 69) * 0.55;       // diagonal gloss, top left
            if (g < -0.80) for (int i = 0; i < 3; i++) t.rgb[i] = t.rgb[i] * 0.78 + 255 * 0.22;
            break;
        }
        if ((h->mat == M_BEZEL || h->mat == M_PVM) && l.z < 93.5 && l.z > 86 && l.y < 62 && fabs(l.x) < 116) {
            t.mat = M_PANEL;
            for (int i = 0; i < 5; i++) {                                  // legend dashes above the knobs
                double cx = -30 + 22 * i;
                if (l.y > 45.5 && l.y < 47.4 && fabs(l.x - cx) < 6.5) t.mat = M_GREYBTN;
            }
            static const double hole[6][2] = {{-62, 46}, {-50, 46}, {-62, 34}, {-50, 34}, {-62, 22}, {-50, 22}};
            for (int i = 0; i < 6; i++) if (hypot(l.x - hole[i][0], l.y - hole[i][1]) < 3.4) t.mat = M_BLACK;
        }
        if (h->mat == M_KNOB) {
            int ki = (int)(l.z / 100.0) - 1; double zz = l.z - 100.0 * (ki + 1);
            static const double KA[5] = {0, -35, 20, -12, 42};
            double a = KA[ki] * M_PI / 180, ux = l.x * cos(a) + l.y * sin(a), uy = -l.x * sin(a) + l.y * cos(a);
            if (zz > 4.5 && fabs(ux) < 0.9 && uy > 1.5 && uy < 7) t.mat = M_GREYBTN;
        }
        if (h->mat == M_PVM && l.x > 121.0 && l.y > 150 && l.y < 225 && l.z < 30 && l.z > -80 && fmod(l.y + 1000, 7) < 2.6) t.mat = M_PANEL;
        if ((h->mat == M_PVM || h->mat == M_BEZEL) && l.y > 239.6 && l.z < -5 && fabs(l.x) < 88 && fmod(l.z + 1000, 8) < 3) t.mat = M_PANEL;
        break;
    }
    case G_POCKET:
        if (h->mat == M_ORANGE && l.z > 8.2) {
            double bx = fabs(l.x) - (31.5 - 5), by = fabs(l.y - 108.5) - (34.5 - 5);
            double d = hypot(mx(bx, 0), mx(by, 0)) + mn(mx(bx, by), 0) - 5;
            if (d < 0) {
                if (fabs(l.x) < 26.5 && fabs(l.y - 106.5) < 24) {
                    double u = (l.x + 26.5) / 53, v = (130.5 - l.y) / 48;
                    t.emis = 1; menu(u, v, t.rgb);
                    if (py % 3 == 2) for (int i = 0; i < 3; i++) t.rgb[i] *= 0.80;
                    if (u * 0.9 + v * 0.6 < 0.20) for (int i = 0; i < 3; i++) t.rgb[i] = t.rgb[i] * 0.86 + 255 * 0.14;
                } else t.mat = M_BEZELDARK;
            }
        }
        break;
    case G_CAP:
        if (h->mat == M_YELLOW && l.z > 13.0 && fabs(l.x) < 30) {
            double fx = (l.x + TXTCOLS * 1.1 / 2) / 1.1, fy = (150.6 - l.y) / 1.1;
            int col = (int)floor(fx), row = (int)floor(fy);
            if (col >= 0 && col < TXTCOLS && row >= 0 && row < 5 && TXT[row][col]) t.mat = M_YTEXT;
            static const char *EMB[7] = {"..###..", ".#...#.", "#..#..#", "#.#.#.#", "#.###.#", ".#...#.", "..###.."};
            int ec = (int)floor((l.x + 3.85) / 1.1), er = (int)floor((160.0 - l.y) / 1.1);
            if (ec >= 0 && ec < 7 && er >= 0 && er < 7 && EMB[er][ec] == '#') t.mat = M_YTEXT;
        }
        break;
    case G_PAD:
        if (h->mat == M_PAD && n.y > 0.7 && l.y > 17.5) {
            if (fabs(l.x) < 29 && fabs(l.z) < 14.5) t.mat = M_PADDARK;
            for (int s = -1; s <= 1; s += 2) {
                double dx = l.x - s * 8, dz = l.z - 3;
                double ca = cos(-0.49), sa = sin(-0.49);
                double uu = dx * ca - dz * sa, ww = dx * sa + dz * ca;
                if (fabs(uu) < 6.4 && fabs(ww) < 2.4) t.mat = M_DPAD;
            }
        }
        break;
    case G_ADAPT:
        if (h->mat == M_PAD && l.z > 13.2) {
            if (fabs(l.x - 4) < 15 && l.y > 6 && l.y < 13) t.mat = M_DPAD;
        }
        break;
    default: break;
    }
    return t;
}

// ------------------------------------------------------------------ main
static V LDIR;

static double shadow_ray(V p, V n) {
    V o = add(p, mul(n, 0.9));
    double t = 0.6;
    for (int i = 0; i < 70; i++) {
        double d = map(add(o, mul(LDIR, t)));
        if (d < 0.06) return 0.0;
        t += mx(d, 0.7);
        if (t > 700) break;
    }
    return 1.0;
}

static double occlusion(V p, V n) {
    double ao = 1.0;
    static const double hs[3] = {2.0, 5.0, 11.0};
    for (int i = 0; i < 3; i++) {
        double d = map(add(p, mul(n, hs[i])));
        ao -= mx(0.0, (hs[i] - d) / hs[i]) * 0.16;
    }
    return clampd(ao, 0.55, 1.0);
}

int main(int argc, char **argv) {
    const char *outp = argc > 1 ? argv[1] : "out.bin";
    build_text();
    double phi = 30.0 * M_PI / 180, pit = 30.0 * M_PI / 180;
    V c = v3(cos(pit) * sin(phi), sin(pit), cos(pit) * cos(phi));
    V rgt = nrm(cross(v3(0, 1, 0), c));
    V up = cross(c, rgt);
    V d = mul(c, -1.0);
    V target = v3(0, 100, 0);
    LDIR = nrm(v3(-0.45, 0.85, 0.50));

    // transforms
    XF_PVM = mkxf(v3(86, 0, -50), 10, 0, 1.0);
    XF_ST = mkxf(v3(-104, 0, 24), 18, 0, 1.4);
    XF_PK = mkxf(wld(v3(0, 22, 18), &XF_ST), 18, -20, 1.4);
    XF_PAD = mkxf(v3(78, 0, 118), 5, 0, 1.0);
    XF_AD = mkxf(v3(-38, 0, 128), -12, 0, 1.0);

    // cables (world space)
    {
        V p0 = wld(v3(-8, 192, 0), &XF_PK);
        bez(p0, add(p0, v3(-4, 36, -14)), v3(12, 128, -92), v3(60, 80, -120), 30, 2.3, M_BLACK);            // VGA to the monitor
        bez(v3(60, 80, -120), v3(80, 40, -122), v3(86, 8, -118), v3(80, 2.4, -104), 14, 2.3, M_BLACK);
        V u0 = wld(v3(26, 186, 0), &XF_PK);
        bez(u0, add(u0, v3(8, 34, -24)), v3(-55, 130, -85), v3(-150, 90, -56), 26, 2.0, M_BLACK);           // SNAC: over the back,
        bez(v3(-150, 90, -56), v3(-215, 40, -40), v3(-205, 3, -10), v3(-188, 2.4, 40), 22, 2.0, M_BLACK);   // down the left side,
        bez(v3(-188, 2.4, 40), v3(-175, 2.4, 100), v3(-120, 2.4, 140), wld(v3(-24, 9, 2), &XF_AD), 22, 2.0, M_BLACK);  // to the adapter
        V k0 = wld(v3(0, 6, 11), &XF_PK);
        bez(k0, v3(k0.x + 10, 5, 100), v3(-60, 2.4, 150), v3(-120, 2.4, 140), 14, 2.6, M_BRAID);
        bez(v3(-120, 2.4, 140), v3(-160, 2.4, 138), v3(-215, 0, 80), v3(-216, -9, 60), 22, 2.6, M_BRAID);   // braided charging cable
        bez(wld(v3(0, 11, -24), &XF_PAD), v3(60, 6, 70), v3(-5, 2.4, 75), wld(v3(24, 9, 2), &XF_AD), 20, 1.8, M_BLACK);   // pad cable
    }

    uint8_t *rgbbuf = calloc(W * H * 3, 1), *grpbuf = calloc(W * H, 1), *matbuf = calloc(W * H, 1), *emibuf = calloc(W * H, 1);
    float *depth = calloc(W * H, sizeof(float)), *nbuf = calloc(W * H * 3, sizeof(float));

    #pragma omp parallel for schedule(dynamic, 4)
    for (int j = 0; j < H; j++) {
        for (int i = 0; i < W; i++) {
            double sx = (i + 0.5 - W / 2.0) / K, sy = ((H / 2.0 - j - 0.5) - YOFF / DIV) / K;
            V o = add(add(add(target, mul(rgt, sx)), mul(up, sy)), mul(c, 900));
            double t = 0; int hit = 0;
            for (int s = 0; s < 220; s++) {
                V p = add(o, mul(d, t));
                double dd = map(p);
                if (dd < 0.03) { hit = 1; break; }
                t += dd * 0.92;
                if (t > 1800) break;
            }
            int idx = j * W + i;
            if (!hit) continue;
            V p = add(o, mul(d, t));
            map(p);
            Hit h = best;
            V n = normal_at(p);
            Tex tx = resolve(&h, p, n, i, j);
            double col[3];
            if (tx.emis) { col[0] = tx.rgb[0]; col[1] = tx.rgb[1]; col[2] = tx.rgb[2]; }
            else {
                double diff = mx(dot(n, LDIR), 0);
                double sh = diff > 0 ? shadow_ray(p, n) : 0.0;
                double ao = occlusion(p, n);
                double v = (0.30 + 0.70 * diff * sh) * ao;
                int lv = (int)(v * 4.2); if (lv > 3) lv = 3; if (lv < 0) lv = 0;
                if (GLOSS[tx.mat] && sh > 0.5) {
                    V hv = nrm(add(LDIR, c));
                    if (pow(mx(dot(n, hv), 0), 60.0) > 0.55) lv = 4;
                }
                col[0] = RAMP[tx.mat][lv][0]; col[1] = RAMP[tx.mat][lv][1]; col[2] = RAMP[tx.mat][lv][2];
            }
            for (int k = 0; k < 3; k++) rgbbuf[idx * 3 + k] = (uint8_t)clampd(col[k], 0, 255);
            grpbuf[idx] = h.grp; matbuf[idx] = tx.mat; emibuf[idx] = tx.emis;
            depth[idx] = (float)t;
            nbuf[idx * 3] = n.x; nbuf[idx * 3 + 1] = n.y; nbuf[idx * 3 + 2] = n.z;
        }
    }
    FILE *f = fopen(outp, "wb");
    int hdr[2] = {W, H};
    fwrite(hdr, sizeof(int), 2, f);
    fwrite(rgbbuf, 1, W * H * 3, f); fwrite(grpbuf, 1, W * H, f); fwrite(matbuf, 1, W * H, f); fwrite(emibuf, 1, W * H, f);
    fwrite(depth, sizeof(float), W * H, f); fwrite(nbuf, sizeof(float), W * H * 3, f);
    fclose(f);

    // anchors for the post pass: where Jr. stands (top of the monitor) in pixels
    V jr = wld(v3(58, 241.5, 40), &XF_PVM);
    V rel = sub(jr, target);
    { FILE *af = fopen("anchor.txt", "w"); fprintf(af, "%.2f %.2f\n", W / 2.0 + dot(rel, rgt) * K - 0.5, H / 2.0 - dot(rel, up) * K - 0.5 - YOFF / DIV); fclose(af); }
    printf("OK %d x %d\n", W, H);
    return 0;
}
