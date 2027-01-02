/* Carved rock (bake/cave_shell/carved.py). carved_form(): how deep points lie in rock worn by water and broken by falls. thin_mesh(): a surface thinned by quadric errors, a point only ever moved onto another (Garland and Heckbert's half-edge collapse), cheapest first, ties by the edge's points, so the result is one for one input. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

typedef struct { double cost; int32_t from, to; uint32_t stamp; } Step;
typedef struct { Step *rows; int64_t count, room; } Heap;

static int before(const Step *a, const Step *b) {
    if (a->cost != b->cost) return a->cost < b->cost;
    if (a->from != b->from) return a->from < b->from;
    return a->to < b->to;
}

static int push(Heap *h, Step s) {
    if (h->count == h->room) {
        int64_t room = h->room * 2 + 1024;
        Step *rows = realloc(h->rows, (size_t)room * sizeof(Step));
        if (!rows) return 0;
        h->rows = rows; h->room = room;
    }
    int64_t i = h->count++;
    while (i > 0) {
        int64_t up = (i - 1) / 2;
        if (!before(&s, &h->rows[up])) break;
        h->rows[i] = h->rows[up]; i = up;
    }
    h->rows[i] = s;
    return 1;
}

static Step pop(Heap *h) {
    Step top = h->rows[0], last = h->rows[--h->count];
    int64_t i = 0;
    for (;;) {
        int64_t k = 2 * i + 1;
        if (k >= h->count) break;
        if (k + 1 < h->count && before(&h->rows[k + 1], &h->rows[k])) k++;
        if (!before(&h->rows[k], &last)) break;
        h->rows[i] = h->rows[k]; i = k;
    }
    if (h->count) h->rows[i] = last;
    return top;
}

typedef struct { int32_t *rows; int32_t count, room; } List;

static int add(List *l, int32_t t) {
    if (l->count == l->room) {
        int32_t room = l->room * 2 + 8;
        int32_t *rows = realloc(l->rows, (size_t)room * sizeof(int32_t));
        if (!rows) return 0;
        l->rows = rows; l->room = room;
    }
    l->rows[l->count++] = t;
    return 1;
}

static void normal_of(const double *v, int32_t a, int32_t b, int32_t c, double *n) {
    double u[3], w[3];
    for (int k = 0; k < 3; k++) { u[k] = v[3 * b + k] - v[3 * a + k]; w[k] = v[3 * c + k] - v[3 * a + k]; }
    n[0] = u[1] * w[2] - u[2] * w[1]; n[1] = u[2] * w[0] - u[0] * w[2]; n[2] = u[0] * w[1] - u[1] * w[0];
}

static double error_at(const double *q, const double *p) {
    double x = p[0], y = p[1], z = p[2];
    return q[0] * x * x + 2 * q[1] * x * y + 2 * q[2] * x * z + 2 * q[3] * x + q[4] * y * y + 2 * q[5] * y * z + 2 * q[6] * y + q[7] * z * z + 2 * q[8] * z + q[9];
}

/* points n x 3, tone n, held n, triangles m x 3 (changed in place; a gone one is -1). Ends at `most` cost (units squared) or `least` triangles. Returns
   the triangles left, or -1 without memory. */
int64_t thin_mesh(int64_t n, const double *v, const double *tone, const uint8_t *held, int64_t m, int32_t *tri, double most, int64_t least, double tone_cost,
                  double longest) {
    double *q = calloc((size_t)n * 11, sizeof(double));
    uint32_t *stamp = calloc((size_t)n, sizeof(uint32_t));
    List *of = calloc((size_t)n, sizeof(List));
    int32_t *mark = malloc((size_t)n * sizeof(int32_t));
    Heap h = {0};
    int64_t left = m, out = -1;
    if (!q || !stamp || !of || !mark) goto done;
    memset(mark, 0xff, (size_t)n * sizeof(int32_t));
    for (int64_t t = 0; t < m; t++) {
        double k[3];
        normal_of(v, tri[3 * t], tri[3 * t + 1], tri[3 * t + 2], k);
        double size = sqrt(k[0] * k[0] + k[1] * k[1] + k[2] * k[2]);
        for (int c = 0; c < 3; c++) if (!add(&of[tri[3 * t + c]], (int32_t)t)) goto done;
        if (size < 1e-12) continue;
        for (int c = 0; c < 3; c++) k[c] /= size;
        const double *p = v + 3 * tri[3 * t];
        double d = -(k[0] * p[0] + k[1] * p[1] + k[2] * p[2]), w = size * 0.5;
        double row[10] = {k[0] * k[0], k[0] * k[1], k[0] * k[2], k[0] * d, k[1] * k[1], k[1] * k[2], k[1] * d, k[2] * k[2], k[2] * d, d * d};
        for (int c = 0; c < 3; c++) {
            double *to = q + 11 * (int64_t)tri[3 * t + c];
            for (int i = 0; i < 10; i++) to[i] += w * row[i];
            to[10] += w;
        }
    }
#define COST(a, b, name) double name; { double sum[10]; const double *qa = q + 11 * (int64_t)(a), *qb = q + 11 * (int64_t)(b); \
        for (int i = 0; i < 10; i++) sum[i] = qa[i] + qb[i]; \
        double dt = tone[a] - tone[b], dx = v[3 * (a)] - v[3 * (b)], dy = v[3 * (a) + 1] - v[3 * (b) + 1], dz = v[3 * (a) + 2] - v[3 * (b) + 2]; \
        double long2 = dx * dx + dy * dy + dz * dz; \
        name = fabs(error_at(sum, v + 3 * (b))) / fmax(qa[10] + qb[10], 1e-9) + tone_cost * dt * dt + 1e-6 * long2; \
        if (long2 > longest * longest) name = 1e30; }
    for (int64_t t = 0; t < m; t++) for (int c = 0; c < 3; c++) {
        int32_t a = tri[3 * t + c], b = tri[3 * t + (c + 1) % 3];
        if (!held[a]) { COST(a, b, cost) if (cost <= most && !push(&h, (Step){cost, a, b, 0})) goto done; }
        if (!held[b]) { COST(b, a, cost) if (cost <= most && !push(&h, (Step){cost, b, a, 0})) goto done; }
    }
    int32_t turn = 0;
    while (h.count && left > least) {
        Step s = pop(&h);
        int32_t a = s.from, b = s.to;
        if (s.stamp != stamp[a] + stamp[b] || !of[a].count || !of[b].count) continue;
        int shared = 0, common = 0, bad = 0;
        turn++;
        for (int32_t i = 0; i < of[b].count; i++) { const int32_t *t = tri + 3 * (int64_t)of[b].rows[i]; for (int c = 0; c < 3; c++) mark[t[c]] = turn; }
        mark[a] = mark[b] = -1;
        for (int32_t i = 0; i < of[a].count && !bad; i++) {
            const int32_t *t = tri + 3 * (int64_t)of[a].rows[i];
            int has = t[0] == b || t[1] == b || t[2] == b;
            shared += has;
            for (int c = 0; c < 3; c++) if (mark[t[c]] == turn) { mark[t[c]] = turn - 1 > 0 ? -2 : -2; common++; }
            if (has) continue;
            double was[3], is[3];
            int32_t to[3] = {t[0] == a ? b : t[0], t[1] == a ? b : t[1], t[2] == a ? b : t[2]};
            normal_of(v, t[0], t[1], t[2], was); normal_of(v, to[0], to[1], to[2], is);
            double dot = was[0] * is[0] + was[1] * is[1] + was[2] * is[2];
            double wl = was[0] * was[0] + was[1] * was[1] + was[2] * was[2], il = is[0] * is[0] + is[1] * is[1] + is[2] * is[2];
            double longest2 = 0;
            for (int c = 0; c < 3; c++) { double e = 0; for (int k = 0; k < 3; k++) { double o = v[3 * to[c] + k] - v[3 * to[(c + 1) % 3] + k]; e += o * o; } longest2 = fmax(longest2, e); }
            if (il < 1e-10 || il < 0.0064 * longest2 * longest2 || (wl > 1e-14 && (dot <= 0 || dot * dot < 0.2 * wl * il))) bad = 1;
        }
        if (bad || !shared || common != shared || shared > 2) continue;
        for (int32_t i = 0; i < of[a].count; i++) {
            int32_t at = of[a].rows[i], *t = tri + 3 * (int64_t)at;
            if (t[0] == b || t[1] == b || t[2] == b) {
                for (int c = 0; c < 3; c++) if (t[c] != a) {
                    List *l = &of[t[c]];
                    for (int32_t j = 0; j < l->count; j++) if (l->rows[j] == at) { l->rows[j] = l->rows[--l->count]; break; }
                }
                t[0] = t[1] = t[2] = -1; left--;
            } else {
                for (int c = 0; c < 3; c++) if (t[c] == a) t[c] = b;
                if (!add(&of[b], at)) goto done;
            }
        }
        of[a].count = 0;
        for (int i = 0; i < 11; i++) q[11 * (int64_t)b + i] += q[11 * (int64_t)a + i];
        stamp[b]++;
        turn++;
        for (int32_t i = 0; i < of[b].count; i++) {
            const int32_t *t = tri + 3 * (int64_t)of[b].rows[i];
            for (int c = 0; c < 3; c++) {
                int32_t o = t[c];
                if (o == b || mark[o] == turn) continue;
                mark[o] = turn;
                if (!held[b]) { COST(b, o, cost) if (cost <= most && !push(&h, (Step){cost, b, o, stamp[b] + stamp[o]})) goto done; }
                if (!held[o]) { COST(o, b, cost) if (cost <= most && !push(&h, (Step){cost, o, b, stamp[b] + stamp[o]})) goto done; }
            }
        }
    }
    out = left;
done:
    if (of) for (int64_t i = 0; i < n; i++) free(of[i].rows);
    free(q); free(stamp); free(of); free(mark); free(h.rows);
    return out;
}

static uint32_t hashed(int32_t x, int32_t y, int32_t z, uint32_t seed) {
    uint32_t u = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u + seed * 1274126177u;
    u = (u ^ (u >> 13)) * 1274126177u;
    u = (u ^ (u >> 15)) * 2246822519u;
    return u ^ (u >> 16);
}

static const double EDGES[16][3] = {{1, 1, 0}, {-1, 1, 0}, {1, -1, 0}, {-1, -1, 0}, {1, 0, 1}, {-1, 0, 1}, {1, 0, -1}, {-1, 0, -1},
                                    {0, 1, 1}, {0, -1, 1}, {0, 1, -1}, {0, -1, -1}, {1, 1, 0}, {-1, 1, 0}, {0, -1, 1}, {0, -1, -1}};

static double noise(double x, double y, double z, uint32_t seed) {
    double at[3] = {x, y, z}, f[3], u[3], out = 0;
    int32_t i[3];
    for (int k = 0; k < 3; k++) { double low = floor(at[k]); i[k] = (int32_t)low; f[k] = at[k] - low; u[k] = f[k] * f[k] * f[k] * (f[k] * (f[k] * 6 - 15) + 10); }
    for (int c = 0; c < 8; c++) {
        int a = c & 1, b = c >> 1 & 1, d = c >> 2 & 1;
        const double *g = EDGES[hashed(i[0] + a, i[1] + b, i[2] + d, seed) & 15];
        out += (a ? u[0] : 1 - u[0]) * (b ? u[1] : 1 - u[1]) * (d ? u[2] : 1 - u[2]) * (g[0] * (f[0] - a) + g[1] * (f[1] - b) + g[2] * (f[2] - d));
    }
    return out;
}

/* Rounded hollows, high in the middle of one, where `soft`; else the value of the slab a point lies in, 0 to 1. */
static double cells(double x, double y, double z, uint32_t seed, int soft) {
    double at[3] = {x, y, z}, f[3], sum = 0, first = 1e9;
    int32_t i[3];
    uint32_t own = 0;
    for (int k = 0; k < 3; k++) { double low = floor(at[k]); i[k] = (int32_t)low; f[k] = at[k] - low; }
    for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) for (int c = -1; c < 2; c++) {
        uint32_t told = hashed(i[0] + a, i[1] + b, i[2] + c, seed);
        double dx = a + (told & 1023) / 1023.0 - f[0], dy = b + (told >> 10 & 1023) / 1023.0 - f[1], dz = c + (told >> 20 & 1023) / 1023.0 - f[2];
        double d = dx * dx + dy * dy + dz * dz;
        if (d < first) { first = d; own = told; }
        if (soft && d < 2.5) sum += exp(-d / 0.12);
    }
    return soft ? 0.42 - fmin(-0.12 * log(fmax(sum, 1e-9)), 0.8) : (own * 2654435761u >> 22) / 1023.0;
}

static double clip01(double v) { return v < 0 ? 0 : v > 1 ? 1 : v; }

/* Units the form bites into deep rock where it bites most; rock too thin for that stands forward by what it lacks, so that it keeps its form. */
static const double BITES = 2.0;

/* n points (x, y, height) whose depth in the plain rock is phi (under 0: in the hollow), in places of `scale` 0 to 1 behind rock `thick` units deep:
   the carved depth and how wet the rock is. */
void carved_form(int64_t n, const double *p, const float *phi, const float *scale, const float *thick, float *out, float *wet_out) {
    for (int64_t i = 0; i < n; i++) {
        double x = p[3 * i], y = p[3 * i + 1], z = p[3 * i + 2], a = scale[i];
        double lim = fmax(0.33 * (1.5 + 7.5 * clip01(a)), 0.2) * 1.25, back = fmin(5.0, fmax(0.5 * thick[i], 0.05));
        double wx = noise(x / 7 + 17.3, y / 7 + 17.3, z / 7 + 17.3, 1) * 2.6, wy = noise(x / 7 + 34.6, y / 7 + 34.6, z / 7 + 34.6, 2) * 2.6,
               wz = noise(x / 7 + 51.9, y / 7 + 51.9, z / 7 + 51.9, 3) * 2.6;
        double qx = x + wx, qy = y + wy, qz = z + wz;
        double big = noise(qx / 10, qy / 10, qz / 6.5, 11) * 7.0 + noise(qx / 5 + 9, qy / 5 + 9, qz / 14 + 9, 13) * 3.2
                     + noise(qx / 4.2 + 5, qy / 4.2 + 5, qz / 4.2 + 5, 12) * 2.0;
        double wet = clip01(noise(x / 7 + 31, y / 7 + 31, z / 16 + 31, 31) * 3 - 0.25);
        double where = clip01(noise(x / 8 + 51, y / 8 + 51, z / 8 + 51, 51) * 6 + 0.6) * (1 - wet);
        double mid = -1.55 * cells(qx / 3.4, qy / 3.4, qz / 3.4, 21, 1) * (1 - 0.8 * where);
        double small = -0.55 * cells((x + wx * 0.5) / 1.5, (y + wy * 0.5) / 1.5, (z + wz * 0.5) / 1.15, 22, 1) * (1 - 0.9 * where);
        double flute = wet > 0 ? cells((x + wx * 0.35) / 0.9, (y + wy * 0.35) / 0.9, (z + wz * 0.35) / 7.0, 32, 1) * wet * 0.75 : 0;
        double ridge = clip01(1 - fabs(noise((x + wx * 0.4) / 2.3 + 8, (y + wy * 0.4) / 2.3 + 8, (z + wz * 0.4) / 1.3 + 8, 43)) * 2.4);
        double fine = noise(x / 0.65, y / 0.65, z / 0.65, 41) * 0.17 - ridge * ridge * ridge * 0.42 * (1 - 0.7 * wet)
                      + noise((x + wx * 0.3) / 1.7 + 3, (y + wy * 0.3) / 1.7 + 3, (z + wz * 0.3) / 1.7 + 3, 42) * 0.6 * (1 - 0.6 * wet);
        if (where > 0) {
            double rx = 0.92 * x + 0.14 * y + 0.36 * z, ry = -0.07 * x + 0.98 * y - 0.20 * z, rz = -0.38 * x + 0.16 * y + 0.91 * z;
            double slab = cells(rx / 4.2, ry / 3.4, rz / 2.0, 52, 0) - 0.5, chip = cells(rx / 1.5, ry / 1.3, rz / 0.8, 53, 0) - 0.5;
            fine = fine * (1 - 0.8 * where) + where * (slab * 3.6 + chip * 0.9);
        }
        double body = a * (big - 0.7), face = a * (mid * (1 - 0.5 * wet) + small * (1 - wet)) + fmin(a * 3, 1) * (fine - flute + 0.10 * wet);
        double least = a * (BITES - back);
        body = body > 0 ? lim * tanh(body / lim) : -back * tanh(-body / back);
        if (least > 0) { double over = body - least, ease = 0.5 * a; body = least + 0.5 * (over + sqrt(over * over + ease * ease)); }
        double move = body + face;
        out[i] = (float)(phi[i] + (move > 0 ? move : -back * tanh(-move / back)));
        wet_out[i] = (float)wet;
    }
}

/* The noise of carved_form() at n points. */
void carved_noise(int64_t n, const double *p, int64_t seed, double *out) {
    for (int64_t i = 0; i < n; i++) out[i] = noise(p[3 * i], p[3 * i + 1], p[3 * i + 2], (uint32_t)seed);
}

static void nearer(float *at, const float *from, float *best, int64_t i, int64_t j, int64_t x, int64_t y, int64_t z) {
    if (from[3 * j] > 1e8f) return;
    float dx = from[3 * j] - (float)x, dy = from[3 * j + 1] - (float)y, dz = from[3 * j + 2] - (float)z, d = dx * dx + dy * dy + dz * dz;
    if (d < best[i]) { best[i] = d; at[3 * i] = from[3 * j]; at[3 * i + 1] = from[3 * j + 1]; at[3 * i + 2] = from[3 * j + 2]; }
}

/* `phi`, a field under 0 in a hollow on a grid nx x ny x nz, made the distance to its surface in cells, signed as it was. Returns 0 without memory. */
int64_t true_distance(int64_t nx, int64_t ny, int64_t nz, float *phi) {
    int64_t n = nx * ny * nz, step[3] = {ny * nz, nz, 1}, size[3] = {nx, ny, nz};
    float *at = malloc((size_t)n * 3 * sizeof(float)), *best = malloc((size_t)n * sizeof(float));
    if (!at || !best) { free(at); free(best); return 0; }
    for (int64_t i = 0; i < n; i++) { at[3 * i] = 1e9f; best[i] = 1e18f; }
    for (int64_t x = 0; x < nx; x++) for (int64_t y = 0; y < ny; y++) for (int64_t z = 0; z < nz; z++) {
        int64_t i = x * step[0] + y * step[1] + z, c[3] = {x, y, z};
        for (int k = 0; k < 3; k++) {
            if (c[k] + 1 >= size[k]) continue;
            int64_t j = i + step[k];
            if ((phi[i] > 0) == (phi[j] > 0)) continue;
            float t = phi[i] / (phi[i] - phi[j]), p[3] = {(float)x, (float)y, (float)z};
            p[k] += t;
            if (t * t < best[i]) { best[i] = t * t; memcpy(at + 3 * i, p, sizeof p); }
            if ((1 - t) * (1 - t) < best[j]) { best[j] = (1 - t) * (1 - t); memcpy(at + 3 * j, p, sizeof p); }
        }
    }
    for (int turn = 0; turn < 2; turn++) for (int way = 1; way >= -1; way -= 2)
        for (int64_t a = 0; a < nx; a++) for (int64_t b = 0; b < ny; b++) for (int64_t c = 0; c < nz; c++) {
            int64_t x = way > 0 ? a : nx - 1 - a, y = way > 0 ? b : ny - 1 - b, z = way > 0 ? c : nz - 1 - c, i = x * step[0] + y * step[1] + z;
            for (int dx = -1; dx < 2; dx++) for (int dy = -1; dy < 2; dy++) for (int dz = -1; dz < 2; dz++) {
                int64_t u = x + dx, v = y + dy, w = z + dz;
                if ((!dx && !dy && !dz) || u < 0 || v < 0 || w < 0 || u >= nx || v >= ny || w >= nz) continue;
                nearer(at, at, best, i, u * step[0] + v * step[1] + w, x, y, z);
            }
        }
    for (int64_t i = 0; i < n; i++) phi[i] = phi[i] > 0 ? sqrtf(best[i]) : -sqrtf(best[i]);
    free(at); free(best);
    return 1;
}

/* What an eye sees over one square view of n x n rays: 1 where a triangle's back stands more than `behind` before any front, 2 where nothing stands, 0 elsewhere.
   p: m points in the view's own axes (right, up, ahead); a front runs anticlockwise about (right, down) on the picture. */
int64_t seen_from(int64_t k, const double *p, const int64_t *tri, int64_t n, double behind, float *front, float *back, uint8_t *out)
{
    const double near_by = 1e-3;
    for (int64_t i = 0; i < n * n; i++) front[i] = back[i] = 0.0f;
    for (int64_t t = 0; t < k; t++) {
        double in[3][3], c[4][3];
        int kept = 0;
        for (int a = 0; a < 3; a++) for (int b = 0; b < 3; b++) in[a][b] = p[3 * tri[3 * t + a] + b];
        for (int a = 0; a < 3; a++) {
            const double *u = in[a], *w = in[(a + 1) % 3];
            if (u[2] >= near_by) { for (int b = 0; b < 3; b++) c[kept][b] = u[b]; kept++; }
            if ((u[2] >= near_by) != (w[2] >= near_by)) {
                double s = (near_by - u[2]) / (w[2] - u[2]);
                for (int b = 0; b < 3; b++) c[kept][b] = u[b] + (w[b] - u[b]) * s;
                kept++;
            }
        }
        for (int f = 1; f + 1 < kept; f++) {
            const double *v[3] = {c[0], c[f], c[f + 1]};
            double x[3], y[3], q[3];
            for (int a = 0; a < 3; a++) {
                q[a] = 1.0 / v[a][2];
                x[a] = n * 0.5 * (1.0 + v[a][0] * q[a]);
                y[a] = n * 0.5 * (1.0 - v[a][1] * q[a]);
            }
            double area = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
            if (area == 0.0) continue;
            float *z = area > 0.0 ? front : back;
            double lo_x = fmin(x[0], fmin(x[1], x[2])), hi_x = fmax(x[0], fmax(x[1], x[2]));
            double lo_y = fmin(y[0], fmin(y[1], y[2])), hi_y = fmax(y[0], fmax(y[1], y[2]));
            if (hi_x < 0 || hi_y < 0 || lo_x > n || lo_y > n) continue;
            int64_t x0 = (int64_t)fmax(0, floor(lo_x)), x1 = (int64_t)fmin(n - 1, ceil(hi_x));
            int64_t y0 = (int64_t)fmax(0, floor(lo_y)), y1 = (int64_t)fmin(n - 1, ceil(hi_y));
            for (int64_t j = y0; j <= y1; j++)
                for (int64_t i = x0; i <= x1; i++) {
                    double X = i + 0.5, Y = j + 0.5;
                    double a = ((x[1] - X) * (y[2] - Y) - (x[2] - X) * (y[1] - Y)) / area;
                    double b = ((x[2] - X) * (y[0] - Y) - (x[0] - X) * (y[2] - Y)) / area;
                    if (a < -1e-9 || b < -1e-9 || a + b > 1.0 + 1e-9) continue;
                    float d = (float)(a * q[0] + b * q[1] + (1.0 - a - b) * q[2]);
                    if (d > z[j * n + i]) z[j * n + i] = d;
                }
        }
    }
    int64_t open = 0;
    for (int64_t i = 0; i < n * n; i++) {
        out[i] = front[i] == 0.0f && back[i] == 0.0f ? 2 : back[i] > 0.0f && (front[i] == 0.0f || 1.0f / front[i] > 1.0f / back[i] + behind) ? 1 : 0;
        open += out[i] != 0;
    }
    return open;
}
