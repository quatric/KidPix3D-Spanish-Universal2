#include "RLeaf2.h"
#include <math.h>

int RReadBE16x2Checked(const uint8_t *s, uint32_t avail, uint16_t out[2], uint32_t *consumed) {
    if (s && avail > 3) {
        uint16_t raw = (uint16_t)(s[0] | s[1] << 8);   /* the raw first short is read in host order */
        if (raw > 0xb) {
            out[0] = (uint16_t)(s[0] << 8 | s[1]);
            out[1] = (uint16_t)(s[2] << 8 | s[3]);
            if (consumed) *consumed = 4;
            return 1;
        }
    }
    return 0;
}

int RReadBE16Then32Tagged(uint16_t *tag, const uint8_t *s, uint32_t *avail, uint16_t *sh, uint32_t *l, int *consumed) {
    uint32_t a = *avail;
    if (a > 5) {
        *sh = (uint16_t)(s[0] << 8 | s[1]);
        *avail -= 2; *consumed += 2;
        *l = (uint32_t)s[2] << 24 | (uint32_t)s[3] << 16 | (uint32_t)s[4] << 8 | s[5];
        *avail -= 4; *consumed += 4;
        *tag = 0xb;
    }
    return a > 5;
}

int32_t RWalkNext(int32_t base, int32_t stride, int16_t a, int16_t b) {
    int32_t r = base + stride;
    if (stride < 0) r = (base + (((int)a - (int)b) + 1) * stride) - stride;
    return r;
}

double RPointDistance(float x1, float y1, float x2, float y2) {
    if (x1 != x2 || isnan(x1) || isnan(x2) || y2 != y1 || isnan(y2) || isnan(y1))
        return sqrt((double)((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2)));
    return 0.0001;
}

void RMapRectF(float sx, float sy, float ox, float oy, const float in[4], float out[4]) {
    float x = in[0];
    out[1] = in[1] * sy + oy;
    out[0] = x * sx + ox;
    out[2] = in[2] * sx;
    out[3] = in[3] * sy;
}

uint32_t RMapPointRound(float sx, float sy, float ox, float oy, const int16_t pt[2]) {
    int16_t x = (int16_t)(int)((float)(int)pt[0] * sx + ox + 0.5);
    int16_t y = (int16_t)(int)((float)(int)pt[1] * sy + oy + 0.5);
    return (uint32_t)(uint16_t)y << 16 | (uint16_t)x;
}

uint32_t *RCopyWords(const uint32_t *f, const uint32_t *l, uint32_t *d, size_t w) {
    for (long n = (l - f) / (long)w; n > 0; n--) { for (size_t i = 0; i < w; i++) d[i] = f[i]; d += w; f += w; }
    return d;
}
uint32_t *RCopyWordsBack(const uint32_t *f, const uint32_t *l, uint32_t *d, size_t w) {
    for (long n = (l - f) / (long)w; n > 0; n--) { l -= w; d -= w; for (size_t i = 0; i < w; i++) d[i] = l[i]; }
    return d;
}

static uint32_t be32(const uint8_t *p) { return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]; }
static void le32(uint8_t *p, uint32_t v) { p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); p[2] = (uint8_t)(v >> 16); p[3] = (uint8_t)(v >> 24); }
uint32_t RSwapHeader20(const uint8_t *s, uint8_t *d, uint32_t avail) {
    if (!s || !d || avail < 0x14) return 0;
    for (int i = 0; i < 4; i++) le32(d + 4 * i, be32(s + 4 * i));
    d[16] = s[17]; d[17] = s[16];
    d[18] = s[19]; d[19] = s[18];
    return 0x14;
}

void RCopyPairs3(const uint32_t in[6], uint32_t out[6], int order) {
    if (order == -1) {
        uint32_t a = in[4], b = in[5], c = in[2], d = in[3], e = in[0], f = in[1];
        out[0] = a; out[1] = b; out[2] = c; out[3] = d; out[4] = e; out[5] = f;
    } else {
        for (int i = 0; i < 6; i++) out[i] = in[i];
    }
}

uint32_t RColorBytesToFloat(const uint8_t rgba[4], float out[4], uint32_t flags) {
    for (int i = 0; i < 4; i++) out[i] = (float)rgba[i] / 255.0f;
    return flags | 2;
}

void RSwapHalves2(uint32_t a, uint32_t b, uint32_t out[2]) {
    out[0] = a >> 16 | a << 16;
    out[1] = b >> 16 | b << 16;
}

void RSizeOrDefault(int16_t l, int16_t t, int16_t r, int16_t b, int16_t *w, int16_t *h) {
    *w = (int16_t)((r + 1) - l);
    *h = (int16_t)((b + 1) - t);
    if (*w == 0 || *h == 0) { *w = 0x1a; *h = 0x1a; }
}

uint32_t RSelectorCount(uint32_t sel, uint32_t mask, uint32_t explicitCount) {
    if (sel == 0) return explicitCount;
    if (sel == 0x10000) {
        uint32_t v = mask - (mask >> 1 & 0x55555555);
        v = (v >> 2 & 0x33333333) + (v & 0x33333333);
        return (v + (v >> 4) & 0x0f0f0f0f) * 0x01010101 >> 24;
    }
    return sel & 0xffff;
}

void RPinInclusive(const int16_t r[4], int16_t p[2]) {
    if (p[0] < r[0]) p[0] = r[0]; else if (r[2] < p[0]) p[0] = r[2];
    if (p[1] < r[1]) p[1] = r[1]; else if (r[3] < p[1]) p[1] = r[3];
}

void RMatMul3(double o[9], const double a[9], const double b[9]) {
    for (int i = 0; i < 3; i++)
        for (int j = 0; j < 3; j++)
            o[i * 3 + j] = a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j];
}

void RScaleIntsStrided(int *p, const int *end, int stride, float f) {
    for (; p != end; p += stride) {
        *p = (int)((float)*p * f); p += stride;
        *p = (int)((float)*p * f); p += stride;
        *p = (int)((float)*p * f); p += stride;
        *p = (int)((float)*p * f);
    }
}

uint32_t *RPartition32(uint32_t *first, uint32_t *last, uint32_t pivot, RLess32 less) {
    uint32_t *p;
    for (;;) {
        do { p = first; first = p + 1; } while (less(*p, pivot));
        do { last--; } while (less(pivot, *last));
        if (last <= p) break;
        uint32_t t = *p; *p = *last; *last = t;
        first = p + 1;
    }
    return p;
}

uint32_t *RLowerBoundCmp(uint32_t *first, uint32_t *last, uint32_t key, RLess32 less) {
    long n = last - first;
    while (n > 0) {
        long half = n >> 1;
        if (less(first[half], key)) { first += half + 1; n = n - half - 1; } else n = half;
    }
    return first;
}

uint32_t *RUpperBoundCmp(uint32_t *first, uint32_t *last, uint32_t key, RLess32 less) {
    long n = last - first;
    while (n > 0) {
        long half = n >> 1;
        if (!less(key, first[half])) { first += half + 1; n = n - half - 1; } else n = half;
    }
    return first;
}
