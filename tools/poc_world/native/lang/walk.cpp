#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>
#include <algorithm>
template <class T> std::vector<T> part(FILE *f) { uint32_t n; if (fread(&n, 4, 1, f) != 1) return {}; std::vector<T> v(n / sizeof(T)); if (fread(v.data(), 1, n, f) != n) return {}; return v; }
int main(int, char **a) {
  FILE *f = fopen(a[1], "rb"); auto x = part<int32_t>(f), y = part<int32_t>(f), z = part<int32_t>(f); auto te = part<uint8_t>(f); auto ef = part<int32_t>(f); auto d = part<uint8_t>(f), b = part<uint8_t>(f); auto tf = part<int32_t>(f), t = part<int32_t>(f), ns = part<int32_t>(f);
  auto run = [&](const char *w, size_t ops, auto job) { double best = 1e18; long long s = 0; for (int r = 0; r < 301; r++) { auto t0 = std::chrono::steady_clock::now(); s = job(); double e = std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now() - t0).count(); best = std::min(best, e); } printf("C++  %-12s %8.2f ns an op  answer %lld\n", w, best / ops, s); };
  run("room", ns.size(), [&] { long long s = 0; for (int32_t n : ns) { s += x[n] + 3 * y[n] + 7 * z[n]; for (int k = ef[n]; k < ef[n + 1]; k++) { s += d[k] + (b[k] & 1); for (int q = tf[k]; q < tf[k + 1]; q++) if (t[q] >= 0) s += te[t[q]] == te[n]; } } return s; });
  run("flood", 3000, [&] { std::vector<uint8_t> seen(te.size()); std::vector<int32_t> q{ns[0]}; seen[ns[0]] = 1; for (size_t h = 0; h < q.size() && q.size() < 3000; h++) for (int k = ef[q[h]]; k < ef[q[h] + 1]; k++) for (int j = tf[k]; j < tf[k + 1]; j++) { int g = t[j]; if (g >= 0 && !seen[g] && q.size() < 3000) { seen[g] = 1; q.push_back(g); } } long long s = 0; for (int g : q) s += g; return s; });
  run("scan", te.size(), [&] { long long c = 0; for (size_t i = 0; i < te.size(); i++) c += te[i] == te[0] && z[i] == 0; return c; });
}
