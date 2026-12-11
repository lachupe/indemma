// The mountain field's hot loops (bake/mountain/field.py, FEAT.133 step D), in C++ and threaded over rows. Each kernel is the Python
// loop it replaces, float32 operation for float32 operation in the same order (built with the parity flags of bake/native_cache.py:
// no fused multiply-add, no fast math), so its bytes are the Python loop's, which stays the reference and the fallback
// (tests/test_mountain_native.py holds them equal, at several thread counts). A thread owns disjoint rows of what it writes and reads only
// what the last barrier published, so the bytes never depend on the thread count. Built by bake/native.py (C++17, -pthread).
//
//   mountain_area      erode(): the flow accumulation, GULLY_ITERATIONS rounds of area = 1 + inflow
//   mountain_talus     erode(): the thermal pass, returns the number of moves
//   mountain_unpit     unpit(): the fill of closed hollows to their spill level, returns the rounds made
//   mountain_bank      bank_floor(): the level and owner a river's banks take, step by step
//   mountain_lake      lake_reach(): the land under a lake's level joined to it
//   mountain_noise     noise.value_noise() on float64 arrays (its uint32 lattice and lerps, in doubles)
#include <algorithm>
#include <atomic>
#include <cfloat>
#include <cmath>
#include <condition_variable>
#include <cstdint>
#include <cstring>
#include <mutex>
#include <thread>
#include <vector>

namespace {

class Barrier {
public:
    explicit Barrier(int n) : n_(n), waiting_(0), phase_(0) {}
    void wait() {
        std::unique_lock<std::mutex> lock(m_);
        int phase = phase_;
        if (++waiting_ == n_) {
            waiting_ = 0;
            phase_++;
            cv_.notify_all();
        } else {
            cv_.wait(lock, [&] { return phase_ != phase; });
        }
    }
private:
    int n_, waiting_, phase_;
    std::mutex m_;
    std::condition_variable cv_;
};

// fn(tid, first_row, last_row, barrier) on `threads` threads (at most one per row) over rows [0, rows)
template <class F>
void team(int threads, int64_t rows, F fn) {
    int t = (int)std::max<int64_t>(1, std::min<int64_t>(threads, rows));
    Barrier barrier(t);
    auto rows_of = [&](int k, int64_t &a, int64_t &b) { a = rows * k / t; b = rows * (k + 1) / t; };
    if (t == 1) {
        fn(0, (int64_t)0, rows, barrier);
        return;
    }
    std::vector<std::thread> pool;
    for (int k = 1; k < t; k++) {
        int64_t a, b;
        rows_of(k, a, b);
        pool.emplace_back([&, k, a, b] { fn(k, a, b, barrier); });
    }
    int64_t a, b;
    rows_of(0, a, b);
    fn(0, a, b, barrier);
    for (auto &th : pool) th.join();
}

inline float nan_to_num(float x) {
    if (std::isnan(x)) return 0.0f;
    if (std::isinf(x)) return x > 0 ? FLT_MAX : -FLT_MAX;
    return x;
}

}  // namespace

extern "C" {

// frac: 8 planes of rows x cols (the flow's split to the neighbour at (dy[k], dx[k])); area: in = ignored, out = the area after `iters` rounds
void mountain_area(int64_t rows, int64_t cols, const float *frac, const int64_t *dy, const int64_t *dx, int64_t iters, float *area,
                   int64_t threads) {
    int64_t n = rows * cols;
    std::vector<float> other(n);
    for (int64_t k = 0; k < n; k++) area[k] = 1.0f;
    float *first = area, *second = other.data();
    float *final_buf = area;
    int64_t rounds = iters;
    team((int)threads, rows, [&](int, int64_t r0, int64_t r1, Barrier &barrier) {
        float *c = first, *x = second;
        for (int64_t it = 0; it < rounds; it++) {
            for (int64_t j = r0; j < r1; j++)
                for (int64_t i = 0; i < cols; i++) {
                    float inflow = 0.0f;
                    for (int k = 0; k < 8; k++) {
                        int64_t sj = j - dy[k], si = i - dx[k];
                        if (sj < 0 || sj >= rows || si < 0 || si >= cols) continue;
                        int64_t s = sj * cols + si;
                        inflow += frac[k * n + s] * c[s];
                    }
                    x[j * cols + i] = 1.0f + inflow;
                }
            barrier.wait();
            std::swap(c, x);
        }
        if (r0 == 0) final_buf = c;   // thread 0 publishes which buffer holds the result (all swap alike)
    });
    float *cur = final_buf;
    if (cur != area) std::memcpy(area, cur, sizeof(float) * n);
}

// out: the heights, changed in place; returns the points moved over 0.05. rise: TALUS * spacing.
int64_t mountain_talus(int64_t rows, int64_t cols, float *out, const float *share, int64_t iters, double rise, int64_t threads) {
    static const int DY[4] = {0, 1, 0, -1}, DX[4] = {1, 0, -1, 0};
    int64_t n = rows * cols;
    std::vector<float> excess(4 * n);
    std::vector<float> next(n);
    float lim = (float)rise;
    float small = (float)0.05;
    float *first = out;
    float *second = next.data();
    float *final_buf = out;
    std::atomic<int64_t> moved(0);
    team((int)threads, rows, [&](int, int64_t r0, int64_t r1, Barrier &barrier) {
        float *c = first, *x = second;
        for (int64_t it = 0; it < iters; it++) {
            for (int k = 0; k < 4; k++)
                for (int64_t j = r0; j < r1; j++)
                    for (int64_t i = 0; i < cols; i++) {
                        int64_t nj = j + DY[k], ni = i + DX[k];
                        float e = 0.0f;
                        if (nj >= 0 && nj < rows && ni >= 0 && ni < cols) {
                            e = nan_to_num(c[j * cols + i] - c[nj * cols + ni] - lim);
                            e = std::max(e, 0.0f) * 0.125f * share[j * cols + i];
                        }
                        excess[k * n + j * cols + i] = e;
                    }
            barrier.wait();
            int64_t mine = 0;
            for (int64_t j = r0; j < r1; j++)
                for (int64_t i = 0; i < cols; i++) {
                    float delta = 0.0f;
                    for (int k = 0; k < 4; k++) {
                        delta -= excess[k * n + j * cols + i];
                        int64_t sj = j - DY[k], si = i - DX[k];
                        if (sj >= 0 && sj < rows && si >= 0 && si < cols) delta += excess[k * n + sj * cols + si];
                    }
                    if (std::fabs(delta) > small) mine++;
                    x[j * cols + i] = c[j * cols + i] + delta;
                }
            moved += mine;
            barrier.wait();
            std::swap(c, x);
        }
        if (r0 == 0) final_buf = c;
    });
    float *cur = final_buf;
    if (cur != out) std::memcpy(out, cur, sizeof(float) * n);
    return moved.load();
}

// L: the low land; F: the start (cap where dug, L where fixed); fixed: 1 where the point stays L. out: the filled land. Returns rounds made.
int64_t mountain_unpit(int64_t rows, int64_t cols, const float *L, const float *F0, const uint8_t *fixed, float *out, int64_t max_rounds,
                       int64_t threads) {
    static const int DY[8] = {0, 1, 0, -1, 1, 1, -1, -1}, DX[8] = {1, 0, -1, 0, 1, -1, 1, -1};
    int64_t n = rows * cols;
    std::vector<float> a(F0, F0 + n), b(n);
    int T = (int)std::max<int64_t>(1, threads);
    std::vector<int64_t> changed(2 * (size_t)T, 0);
    float *res = a.data();
    std::atomic<int64_t> rounds(0);
    float *pa = a.data(), *pb = b.data();
    team(T, rows, [&](int tid, int64_t r0, int64_t r1, Barrier &barrier) {
        float *F = pa, *G = pb;
        for (int64_t k = 0; k < max_rounds; k++) {
            int64_t diff = 0;
            for (int64_t j = r0; j < r1; j++)
                for (int64_t i = 0; i < cols; i++) {
                    int64_t p = j * cols + i;
                    float m = F[p];
                    for (int d = 0; d < 8; d++) {
                        int64_t nj = j + DY[d], ni = i + DX[d];
                        if (nj < 0 || nj >= rows || ni < 0 || ni >= cols) continue;
                        m = std::min(m, F[nj * cols + ni]);
                    }
                    float g = fixed[p] ? L[p] : std::max(L[p], m);
                    G[p] = g;
                    if (g != F[p]) diff++;
                }
            changed[(k & 1) * T + tid] = diff;
            barrier.wait();
            bool same = false;
            if (k % 8 == 7) {
                int64_t total = 0;
                for (int t = 0; t < T; t++) total += changed[(k & 1) * T + t];
                same = total == 0;
            }
            if (same) {
                if (tid == 0) { rounds = k + 1; res = F; }
                return;
            }
            std::swap(F, G);
            if (k == max_rounds - 1 && tid == 0) { rounds = max_rounds; res = F; }
        }
    });
    std::memcpy(out, res, sizeof(float) * n);
    return rounds.load();
}

// level (-inf off the rivers), owner (-1 off them): in, the rivers' own points; out, after the steps. dist out (float32, 0 on the rivers).
// have out: 1 where a level was taken (the rivers' own points and the points grown to). Steps 1..steps, stops when none is new.
void mountain_bank(int64_t rows, int64_t cols, float *level, int32_t *owner, float *dist, uint8_t *have, int64_t steps, int64_t threads) {
    static const int DY[8] = {-1, -1, -1, 0, 0, 1, 1, 1}, DX[8] = {-1, 0, 1, -1, 1, -1, 0, 1};
    int64_t n = rows * cols;
    std::vector<float> lv2(n), ds2(n);
    std::vector<int32_t> ow2(n);
    std::vector<uint8_t> hv2(n);
    for (int64_t p = 0; p < n; p++) { have[p] = std::isfinite(level[p]) ? 1 : 0; dist[p] = 0.0f; }
    int T = (int)std::max<int64_t>(1, threads);
    std::vector<int64_t> fresh(2 * (size_t)T, 0);
    float *Ls[2] = {level, lv2.data()}, *Ds[2] = {dist, ds2.data()};
    int32_t *Os[2] = {owner, ow2.data()};
    uint8_t *Hs[2] = {have, hv2.data()};
    int final_idx = 0;
    const float NEG = -1e9f, CUT = -1e8f, EPS = 1e-4f;
    team(T, rows, [&](int tid, int64_t r0, int64_t r1, Barrier &barrier) {
        for (int64_t step = 1; step <= steps; step++) {
            int rd = (int)((step - 1) & 1), wr = (int)(step & 1);
            const float *L = Ls[rd]; const float *D = Ds[rd]; const int32_t *O = Os[rd]; const uint8_t *H = Hs[rd];
            float *L2 = Ls[wr], *D2 = Ds[wr]; int32_t *O2 = Os[wr]; uint8_t *H2 = Hs[wr];
            int64_t count = 0;
            for (int64_t j = r0; j < r1; j++)
                for (int64_t i = 0; i < cols; i++) {
                    int64_t p = j * cols + i;
                    L2[p] = L[p]; O2[p] = O[p]; D2[p] = D[p]; H2[p] = H[p];
                    if (H[p]) continue;
                    float grown = NEG;
                    for (int d = 0; d < 8; d++) {
                        int64_t nj = j + DY[d], ni = i + DX[d];
                        if (nj < 0 || nj >= rows || ni < 0 || ni >= cols) continue;
                        int64_t q = nj * cols + ni;
                        float w = H[q] ? L[q] : NEG;
                        grown = std::max(grown, w);
                    }
                    if (!(grown > CUT)) continue;
                    int32_t pick = -1;
                    for (int d = 0; d < 8 && pick < 0; d++) {
                        int64_t nj = j + DY[d], ni = i + DX[d];
                        if (nj < 0 || nj >= rows || ni < 0 || ni >= cols) continue;
                        int64_t q = nj * cols + ni;
                        float lv = H[q] ? L[q] : NEG;
                        if (O[q] >= 0 && lv >= grown - EPS) pick = O[q];
                    }
                    L2[p] = grown; O2[p] = pick; D2[p] = (float)step; H2[p] = 1;
                    count++;
                }
            fresh[(step & 1) * T + tid] = count;
            barrier.wait();
            int64_t total = 0;
            for (int t = 0; t < T; t++) total += fresh[(step & 1) * T + t];
            if (total == 0) {            // nothing new: the state before this step stands
                if (tid == 0) final_idx = rd;
                return;
            }
            if (step == steps && tid == 0) final_idx = wr;
        }
    });
    if (final_idx == 1) {
        std::memcpy(level, lv2.data(), sizeof(float) * n);
        std::memcpy(owner, ow2.data(), sizeof(int32_t) * n);
        std::memcpy(dist, ds2.data(), sizeof(float) * n);
        std::memcpy(have, hv2.data(), n);
    }
}

// level (-inf off the lake), low: the land; lake out: 1 where the lake is. Rounds 1..reach, stops when no point joins.
void mountain_lake(int64_t rows, int64_t cols, float *level, const float *low, uint8_t *lake, int64_t reach, int64_t threads) {
    int64_t n = rows * cols;
    std::vector<float> lv2(n);
    std::vector<uint8_t> lk2(n);
    for (int64_t p = 0; p < n; p++) lake[p] = std::isfinite(level[p]) ? 1 : 0;
    int T = (int)std::max<int64_t>(1, threads);
    std::vector<int64_t> fresh(2 * (size_t)T, 0);
    float *Ls[2] = {level, lv2.data()};
    uint8_t *Ks[2] = {lake, lk2.data()};
    int final_idx = 0;
    const float NEG = -1e9f, CUT = -1e8f;
    team(T, rows, [&](int tid, int64_t r0, int64_t r1, Barrier &barrier) {
        for (int64_t step = 1; step <= reach; step++) {
            int rd = (int)((step - 1) & 1), wr = (int)(step & 1);
            const float *L = Ls[rd]; const uint8_t *K = Ks[rd];
            float *L2 = Ls[wr]; uint8_t *K2 = Ks[wr];
            int64_t count = 0;
            for (int64_t j = r0; j < r1; j++)
                for (int64_t i = 0; i < cols; i++) {
                    int64_t p = j * cols + i;
                    L2[p] = L[p]; K2[p] = K[p];
                    if (K[p]) continue;
                    float grown = NEG;
                    for (int dj = -1; dj <= 1; dj++)
                        for (int di = -1; di <= 1; di++) {
                            int64_t nj = j + dj, ni = i + di;
                            if (nj < 0 || nj >= rows || ni < 0 || ni >= cols) continue;
                            int64_t q = nj * cols + ni;
                            grown = std::max(grown, K[q] ? L[q] : NEG);
                        }
                    if (grown > CUT && low[p] < grown) { L2[p] = grown; K2[p] = 1; count++; }
                }
            fresh[(step & 1) * T + tid] = count;
            barrier.wait();
            int64_t total = 0;
            for (int t = 0; t < T; t++) total += fresh[(step & 1) * T + t];
            if (total == 0) {
                if (tid == 0) final_idx = rd;
                return;
            }
            if (step == reach && tid == 0) final_idx = wr;
        }
    });
    if (final_idx == 1) {
        std::memcpy(level, lv2.data(), sizeof(float) * n);
        std::memcpy(lake, lk2.data(), n);
    }
}

static inline double lattice(uint32_t s) {
    uint32_t h = s & 0x7FFFFFFFu;
    h = ((h ^ (h >> 13)) * 1274126177u) & 0x7FFFFFFFu;
    return (double)((h ^ (h >> 16)) & 0xFFFFu) / 65535.0;
}

// out = value_noise(px, py) for n points (bake/noise.py: the same doubles in the same order)
void mountain_noise(int64_t n, const double *px, const double *py, double *out, int64_t threads) {
    team((int)threads, n, [&](int, int64_t a, int64_t b, Barrier &) {
        for (int64_t k = a; k < b; k++) {
            double x = px[k], y = py[k];
            double fx = std::floor(x), fy = std::floor(y);
            double tx = x - fx, ty = y - fy;
            tx = tx * tx * (3.0 - 2.0 * tx);
            ty = ty * ty * (3.0 - 2.0 * ty);
            uint32_t ia = (uint32_t)(int64_t)fx * 374761393u, jb = (uint32_t)(int64_t)fy * 668265263u;
            double va = lattice(ia + jb), vb = lattice(ia + 374761393u + jb);
            double vc = lattice(ia + jb + 668265263u), vd = lattice(ia + 374761393u + jb + 668265263u);
            double top = va + (vb - va) * tx;
            out[k] = top + ((vc + (vd - vc) * tx) - top) * ty;
        }
    });
}

}  // extern "C"
