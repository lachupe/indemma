/* The story solve's Gauss-Seidel sweeps (bake/land/story.py story_solve()), in C for speed (FEAT.107): the same doubles in the same
 * order as the Python loop, which stays as the fallback and the reference (tests.test_bake_speedups StorySweeps). Built by
 * bake/native.py with the parity flags of tools/native_cache.py (no fused multiply-add, no fast math), so every sum, product and quotient rounds as
 * Python's floats do.
 *
 * Nodes are indices in the order sorted(nodes, key=str), so "sorted(touched, key=str)" is the touched indices ascending.
 * wanted_flag/wanted_val/wanted_seq keep the Python dict `wanted` across calls: a node's value, whether it is in the dict, and when it
 * went in last (a dict keeps that order; *seq counts the insertions). Returns the sweeps made. */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

int64_t story_sweeps(int64_t n_nodes, double *x, const double *anchor_pull, const double *anchor_sum, const double *low,
                     const double *high, const double *start, const uint8_t *frozen,
                     const int64_t *sp_ptr, const int64_t *sp_m, const double *sp_w, const double *sp_c,
                     const int64_t *bd_ptr, const int64_t *bd_m, const double *bd_aim, const int8_t *bd_side, const double *bd_factor,
                     const int64_t *nr_ptr, const int64_t *nr_m,
                     int64_t *dirty, int64_t n_dirty, double w, double tolerance, int64_t passes,
                     uint8_t *wanted_flag, double *wanted_val, int64_t *wanted_seq, int64_t *seq)
{
    uint8_t *mark = calloc((size_t)n_nodes, 1);
    int64_t sweeps = 0;
    if (mark == NULL)
        return -1;
    while (n_dirty > 0 && sweeps < passes) {
        sweeps++;
        int64_t touched = 0;
        for (int64_t k = 0; k < n_dirty; k++) {
            int64_t n = dirty[k];
            if (frozen[n])
                continue;
            double total = anchor_pull[n], weights = anchor_sum[n];
            for (int64_t e = sp_ptr[n]; e < sp_ptr[n + 1]; e++) {
                total += sp_w[e] * (x[sp_m[e]] + sp_c[e]);
                weights += sp_w[e];
            }
            double x_n = x[n];
            for (int64_t e = bd_ptr[n]; e < bd_ptr[n + 1]; e++) {
                double xm = x[bd_m[e]], aim = bd_aim[e];
                if (bd_side[e] > 0) {
                    if (x_n - xm < aim) {
                        total += w * bd_factor[e] * (xm + aim);
                        weights += w * bd_factor[e];
                    }
                } else if (xm - x_n < aim) {
                    total += w * bd_factor[e] * (xm - aim);
                    weights += w * bd_factor[e];
                }
            }
            double aim_n = total / weights;
            double clamped = aim_n < high[n] ? aim_n : high[n];       /* Python's min(high, aim_n) */
            double value = clamped > low[n] ? clamped : low[n];       /* ... and max(low, that) */
            if (value != aim_n) {
                if (!wanted_flag[n]) {
                    wanted_flag[n] = 1;
                    wanted_seq[n] = (*seq)++;
                }
                wanted_val[n] = aim_n - start[n];
            } else {
                wanted_flag[n] = 0;
            }
            if (fabs(value - x_n) > tolerance) {
                for (int64_t e = nr_ptr[n]; e < nr_ptr[n + 1]; e++) {
                    if (!mark[nr_m[e]]) {
                        mark[nr_m[e]] = 1;
                        touched++;
                    }
                }
            }
            x[n] = value;
        }
        n_dirty = 0;
        if (touched) {
            for (int64_t n = 0; n < n_nodes; n++) {
                if (mark[n]) {
                    dirty[n_dirty++] = n;
                    mark[n] = 0;
                }
            }
        }
    }
    free(mark);
    return sweeps;
}
