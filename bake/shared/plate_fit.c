#include <math.h>
#include <stdint.h>

static const double TAU = 6.283185307179586;
static const double HOLE_STEP = 0.1;
static const double HOLE_MARGIN = 0.5;

static double angle_of(float x, float y)
{
    return (double)(float)atan2((double)y, (double)x);
}

static double radius_toward(const double *rim, int64_t count, double angle)
{
    double turns = fmod(angle, TAU);
    if (turns < 0.0)
        turns += TAU;
    turns /= TAU / (double)count;
    double whole = floor(turns);
    int64_t first = (((int64_t)whole) % count + count) % count;
    double t = turns - whole;
    return rim[first] + (rim[(first + 1) % count] - rim[first]) * t;
}

static float distance(float ax, float ay, float bx, float by)
{
    float dx = ax - bx, dy = ay - by;
    return (float)sqrt((double)(dx * dx + dy * dy));
}

static float snapped(float value)
{
    const float step = 0.01f;
    return floorf(value / step + 0.5f) * step;
}

int64_t plate_opening_on(const double *rim, int64_t count, float cx, float cy, float o0, float o1, float o2, float o3)
{
    const float half = 0.5f;
    float ax = o0, ay = o1, bx = o0 + o2, by = o1 + o3;
    float px[8] = {ax, bx, bx, ax, (ax + bx) * half, bx, (ax + bx) * half, ax};
    float py[8] = {ay, ay, by, by, ay, (ay + by) * half, by, (ay + by) * half};
    for (int i = 0; i < 8; i++) {
        float ex = px[i] - cx, ey = py[i] - cy;
        double size = (double)(float)sqrt((double)(ex * ex + ey * ey));
        if (size + HOLE_MARGIN > radius_toward(rim, count, angle_of(ex, ey)))
            return 0;
    }
    return 1;
}

int64_t plate_nearest(const double *rim, int64_t count, float cx, float cy, float sx, float sy, float o0, float o1, float o2, float o3,
                      double inward, double room, double reach, double half, double *ring_io, int64_t *k_io, float *out)
{
    double ring = *ring_io;
    int64_t k = *k_io;
    while (ring <= reach) {
        int64_t around = (int64_t)ceil(TAU * ring / HOLE_STEP);
        if (around < 8)
            around = 8;
        float reach_f = (float)ring;
        for (; k < around; k++) {
            double turn = TAU * ceil((double)k * 0.5) / (double)around * (k % 2 == 1 ? 1.0 : -1.0);
            float angle = (float)(inward + turn);
            float px = snapped(sx + (float)cos((double)angle) * reach_f);
            float py = snapped(sy + (float)sin((double)angle) * reach_f);
            if (half != 0.0 && (double)py * half < 0.0)
                continue;
            if ((double)distance(px, py, cx, cy) <= room + 0.0001
                && plate_opening_on(rim, count, cx, cy, o0 + px - sx, o1 + py - sy, o2, o3)) {
                *ring_io = ring;
                *k_io = k;
                out[0] = px;
                out[1] = py;
                return 1;
            }
        }
        k = 0;
        ring += HOLE_STEP;
    }
    *ring_io = ring;
    *k_io = 0;
    return 0;
}
