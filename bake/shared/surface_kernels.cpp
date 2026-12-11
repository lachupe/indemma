// The surface's band passes' hot loops (bake/surface/surface_blades.py, FEAT.133 step E), in C++ and threaded over rows. Each kernel is
// the numpy code it replaces, double for double in the same order (built with the parity flags of bake/native_cache.py: no fused
// multiply-add, no fast math), so its bytes are the Python code's, which stays the reference and the fallback (tests/test_surface_native.py
// holds them equal, at several thread counts). A thread owns disjoint rows of what it writes and reads only what an earlier call
// published, so the bytes never depend on the thread count. Built by bake/native.py (C++17, -pthread).
//
//   surface_unblade_round   unblade(): one round, the targets of the points to let down (a Jacobi step: every point reads the round's start)
//   surface_unblade_apply   unblade(): the round's move, c[move] = target[move]; returns the points moved
//   surface_l1_clear        crag_all(): the distance (units) to the nearest blocked point by rings of the 4-neighbour dilation
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <thread>
#include <vector>

namespace {

// fn(first_row, last_row) on `threads` threads over rows [0, rows)
template <class F>
void team(int64_t threads, int64_t rows, F fn) {
    int t = (int)std::max<int64_t>(1, std::min<int64_t>(threads, rows));
    if (t == 1) {
        fn((int64_t)0, rows);
        return;
    }
    std::vector<std::thread> pool;
    for (int k = 1; k < t; k++) {
        int64_t a = rows * k / t, b = rows * (k + 1) / t;
        pool.emplace_back([&, a, b] { fn(a, b); });
    }
    fn((int64_t)0, rows / t);
    for (auto &th : pool) th.join();
}

// np.minimum / np.maximum: a NaN in either wins
inline double npmin(double a, double b) { return (a != a) ? a : (b != b) ? b : (a < b ? a : b); }
inline double npmax(double a, double b) { return (a != a) ? a : (b != b) ? b : (a > b ? a : b); }

}  // namespace

extern "C" {

// One round of unblade(): for the interior points (m from every edge) of the H x W grid h (doubles), the target a blade goes down to and
// whether it moves. ways: nways rows of (dy, dx, reach). drop: one value (drop_n == 1) or one per interior point (rows (H - 2m) x (W - 2m)).
// least: NULL or the whole grid's floor (doubles). keep: the whole grid's held points (non-zero). target and move are interior-sized.
void surface_unblade_round(int64_t H, int64_t W, int64_t m, const double *h, const uint8_t *keep, const double *drop, int64_t drop_n,
                           const double *least, int64_t nways, const int64_t *ways, double *target, uint8_t *move, int64_t threads) {
    int64_t ch = H - 2 * m, cw = W - 2 * m;
    team(threads, ch, [&](int64_t r0, int64_t r1) {
        for (int64_t y = r0; y < r1; y++) {
            int64_t gy = y + m;
            for (int64_t x = 0; x < cw; x++) {
                int64_t gx = x + m;
                double c = h[gy * W + gx];
                double tgt = INFINITY;
                double dr = drop_n == 1 ? drop[0] : drop[y * cw + x];
                for (int64_t w = 0; w < nways; w++) {
                    int64_t dy = ways[w * 3], dx = ways[w * 3 + 1], reach = ways[w * 3 + 2];
                    double left = INFINITY, right = INFINITY;
                    for (int64_t k = 1; k <= reach; k++) {
                        left = npmin(left, h[(gy - k * dy) * W + (gx - k * dx)]);
                        right = npmin(right, h[(gy + k * dy) * W + (gx + k * dx)]);
                    }
                    bool blade = (c - left > dr) && (c - right > dr);
                    if (blade) tgt = npmin(tgt, npmax(left, right) + 0.25);
                }
                if (least) tgt = npmax(tgt, least[gy * W + gx]);
                bool mv = std::isfinite(tgt) && !keep[gy * W + gx] && (tgt < c - 1e-6);
                target[y * cw + x] = tgt;
                move[y * cw + x] = mv ? 1 : 0;
            }
        }
    });
}

// c[move] = target[move] on the interior of h; returns the number of points moved
int64_t surface_unblade_apply(int64_t H, int64_t W, int64_t m, double *h, const double *target, const uint8_t *move, int64_t threads) {
    int64_t ch = H - 2 * m, cw = W - 2 * m;
    int64_t total = 0;
    std::vector<int64_t> per(ch, 0);
    team(threads, ch, [&](int64_t r0, int64_t r1) {
        for (int64_t y = r0; y < r1; y++) {
            int64_t n = 0;
            for (int64_t x = 0; x < cw; x++)
                if (move[y * cw + x]) {
                    h[(y + m) * W + (x + m)] = target[y * cw + x];
                    n++;
                }
            per[y] = n;
        }
    });
    for (int64_t y = 0; y < ch; y++) total += per[y];
    return total;
}

// The distance (units, float) from each point to the nearest blocked point (block != 0), as crag_all()'s rings of the 4-neighbour dilation
// give it: `margin - 1` rings, a ring k setting k * unit where the point is reached and the distance is still `clear` or more; `clear`
// where no ring reaches. Exact on the integer (Manhattan) distance, two passes.
void surface_l1_clear(int64_t H, int64_t W, const uint8_t *block, float *out, int64_t margin, double clear, double unit) {
    const int32_t BIG = 1 << 28;
    std::vector<int32_t> d((size_t)(H * W));
    for (int64_t y = 0; y < H; y++)
        for (int64_t x = 0; x < W; x++) {
            int32_t v = block[y * W + x] ? 0 : BIG;
            if (v) {
                if (y > 0) v = std::min(v, d[(y - 1) * W + x] + 1);
                if (x > 0) v = std::min(v, d[y * W + x - 1] + 1);
            }
            d[y * W + x] = v;
        }
    for (int64_t y = H - 1; y >= 0; y--)
        for (int64_t x = W - 1; x >= 0; x--) {
            int32_t v = d[y * W + x];
            if (v) {
                if (y + 1 < H) v = std::min(v, d[(y + 1) * W + x] + 1);
                if (x + 1 < W) v = std::min(v, d[y * W + x + 1] + 1);
            }
            d[y * W + x] = v;
        }
    // the loop itself on each distance: set at ring k = d, set again at the later rings while it is still `clear` or more
    std::vector<float> lut((size_t)std::max<int64_t>(margin, 1));
    float cf = (float)clear;
    for (int64_t k0 = 0; k0 < margin; k0++) {
        if (k0 == 0) { lut[0] = 0.0f; continue; }
        float v = cf;
        for (int64_t k = k0; k < margin; k++)
            if (v >= cf) v = (float)((double)k * unit);
        lut[k0] = v;
    }
    for (int64_t i = 0; i < H * W; i++) out[i] = d[i] < margin ? lut[d[i]] : cf;
}

}  // extern "C"
