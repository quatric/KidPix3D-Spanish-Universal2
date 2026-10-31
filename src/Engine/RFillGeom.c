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

void RRectMoveBy(RFillRect *r, uint32_t p, int16_t prevH, int16_t prevV) {
    int16_t dh = (int16_t)((int16_t)p - prevH), dv = (int16_t)((int16_t)(p >> 16) - prevV);
    r->left += dh; r->right += dh; r->top += dv; r->bottom += dv;
}

void RParticleDefaults(int16_t out[3]) { out[0] = 5; out[1] = 10; out[2] = 0x32; }

void RParticleSetPosition(uint32_t p, float *x, float *y, int16_t *h, int16_t *v) {
    *x = (float)(int)(int16_t)p;
    *y = (float)((int)p >> 16);
    *h = (int16_t)p; *v = (int16_t)(p >> 16);
}

void RCrosshairRects(int16_t left, int16_t top, int16_t right, int16_t bottom, RCrossRect *v, RCrossRect *hz) {
    float w = (float)(int)(int16_t)(right - left), h = (float)(int)(int16_t)(bottom - top);
    v->x = w * 0.5f; v->y = 0; v->w = 0.5f; v->h = w;
    hz->x = 0; hz->y = h * 0.5f; hz->w = h; hz->h = 0.5f;
}
