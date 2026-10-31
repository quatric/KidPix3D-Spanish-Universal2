#include "RFillGeom.h"

RFillRect RFillCentre(RFillRect t, uint32_t p) {
    int16_t h = (int16_t)p, v = (int16_t)(p >> 16);
    int16_t dh = (int16_t)(h - (int16_t)((t.right - t.left) / 2));
    int16_t dv = (int16_t)(v - (int16_t)((t.bottom - t.top) / 2));
    RFillRect r = { (int16_t)(t.left + dh), (int16_t)(t.top + dv), (int16_t)(t.right + dh), (int16_t)(t.bottom + dv) };
    return r;
}

void RFillSplitPoint(uint32_t packed, int16_t *h, int16_t *v) {
    *h = (int16_t)packed;
    *v = (int16_t)(packed >> 16);
}

int RGradientCopyStops(const RGradientStop *src, unsigned count, RGradientStop *dst, int16_t *lastIndex) {
    if (count >= 9) return 0;
    *lastIndex = (int16_t)(count - 1);
    for (unsigned i = 0; i < count; i++) dst[i] = src[i];
    return (int)count;
}

void RFillOriginShift(RFillRect *a, RFillRect *b) {
    int16_t dh = (int16_t)-a->left, dv = (int16_t)-a->top;
    a->left += dh; a->right += dh; a->top += dv; a->bottom += dv;
    b->left += dh; b->right += dh; b->top += dv; b->bottom += dv;
}
