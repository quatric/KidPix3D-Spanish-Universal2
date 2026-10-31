#include "RLeaf.h"

uint32_t RVecGet32(const uint32_t *b, const uint32_t *e, int16_t i) {
    if (i >= 0 && (uint32_t)i < (uint32_t)(e - b)) return b[i];
    return 0;
}
uint16_t RVecGet16(const uint16_t *b, const uint16_t *e, int16_t i) {
    if (i >= 0 && (uint32_t)i < (uint32_t)(e - b)) return b[i];
    return 0;
}

uint32_t *RCopy12(const uint32_t *f, const uint32_t *l, uint32_t *d) {
    for (; f != l; f += 3) {
        if (d) { d[0] = f[0]; d[1] = f[1]; d[2] = f[2]; }
        d += 3;
    }
    return d;
}
uint32_t *RCopy8(const uint32_t *f, const uint32_t *l, uint32_t *d) {
    for (long n = (l - f) / 2; n > 0; n--) { d[0] = f[0]; d[1] = f[1]; d += 2; f += 2; }
    return d;
}
uint32_t *RCopyBack8(const uint32_t *f, const uint32_t *l, uint32_t *d) {
    for (long n = (l - f) / 2; n > 0; n--) { d[-2] = l[-2]; d[-1] = l[-1]; d -= 2; l -= 2; }
    return d;
}
uint32_t *RCopyBack12(const uint32_t *f, const uint32_t *l, uint32_t *d) {
    for (long n = (l - f) / 3; n > 0; n--) { d[-3] = l[-3]; d[-2] = l[-2]; d[-1] = l[-1]; d -= 3; l -= 3; }
    return d;
}
uint8_t *RCopyBack3(const uint8_t *f, const uint8_t *l, uint8_t *d) {
    for (long n = (l - f) / 3; n > 0; n--) { d[-3] = l[-3]; d[-2] = l[-2]; d[-1] = l[-1]; d -= 3; l -= 3; }
    return d;
}

int RFixedMul16(int a, int b) {
    return (int)((double)a * 1.52587890625e-05 * (double)b * 1.52587890625e-05 * 65536.0);
}
void RInvertRGB3(const uint8_t in[3], uint8_t out[3]) { for (int i = 0; i < 3; i++) out[i] = (uint8_t)~in[i]; }

int RPointInRecord(int16_t id, int16_t l, int16_t t, int16_t r, int16_t b, const int16_t p[2]) {
    if (id == -1) return 0;
    return !(p[0] < l || r <= p[0] || p[1] < t) && p[1] < b;
}
void RSwap4x16(const uint16_t in[4], uint16_t out[4]) {
    for (int i = 0; i < 4; i++) out[i] = (uint16_t)((in[i] << 8) | (in[i] >> 8));
}
int RCompareTriple(const int *a, const int *b) {
    if (!a || !b) return 0;
    for (int i = 0; i < 3; i++) if (a[i] != b[i]) return a[i] - b[i];
    return 0;
}
const uint32_t *const *RUpperBound(const uint32_t *const *first, const uint32_t *const *last, const uint32_t *key) {
    long n = last - first;
    while (n > 0) {
        long half = n >> 1;
        if (*first[half] <= *key) { first += half + 1; n = n - half - 1; } else n = half;
    }
    return first;
}
void RClampToLimit(int16_t limit, int16_t v, int16_t *out, int16_t *clamped) {
    if (limit < v) { *out = limit; *clamped = 1; } else { *out = v; *clamped = 0; }
}
float RUnitScale254(int16_t u) { return u == 0 ? 254.0f : (float)(int)u * 254.0f; }
void RSplitTens(uint32_t n, int16_t *tens, int16_t *units) {
    int16_t t = (int16_t)(n / 10);
    *tens = (int16_t)(*tens + t);
    *units = (int16_t)((int16_t)n + *units + t * -10);
}
int RCompareUnsigned(uint32_t a, uint32_t b) { return b <= a ? (a != b) : -1; }
void RPairAt(const int16_t *p, int16_t count, int16_t i, int16_t *hi, int16_t *lo) {
    if (i < 0 || count <= i) { *hi = 0; *lo = 0; return; }
    *hi = p[i * 2]; *lo = p[i * 2 + 1];
}
int RHasHandleForMode(int16_t mode, const void *a, const void *b) {
    if (mode == 0x1975) return a != 0;
    if (mode == 0x1976) return b != 0;
    return 0;
}
const void *RPickHandle(const void *p, const void *s, int16_t o) {
    const void *v = p;
    if (v == 0 || o != 0) {
        v = s;
        if (v != 0 && o == 0) v = 0;
    }
    return v;
}
void RRowShift(int16_t *top, int16_t *bottom, int16_t rowH, int16_t row, int16_t target) {
    int16_t d = (int16_t)((target - *top) + rowH * row);
    *top = (int16_t)(*top + d);
    *bottom = (int16_t)(*bottom + d);
}
uint32_t RLookupDescending(const uint32_t *p, int16_t count, uint32_t key, uint32_t fallback) {
    for (int16_t i = 0; i != count; i++) {
        if (p[i * 2] < key) return fallback;
        if (key == p[i * 2]) return p[i * 2 + 1];
    }
    return fallback;
}
