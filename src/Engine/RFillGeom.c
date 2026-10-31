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

int RRingCursorGeom(int16_t left, int16_t top, int16_t right, int16_t bottom, RRingCursor *o) {
    float w = (float)(int)(int16_t)(right - left), h = (float)(int)(int16_t)(bottom - top);
    float r = w * 0.5f;
    if (3.0f > r) return 0;
    o->cx = w * 0.5f + 1.0f; o->cy = h * 0.5f + 1.0f;
    o->outerR = r; o->innerR = r - 0.7f;
    return 1;
}

void RToolCentre(int16_t left, int16_t top, int16_t right, int16_t bottom, int16_t *h, int16_t *v) {
    *h = (int16_t)(((int)left + (int)right) / 2);
    *v = (int16_t)(((int)top + (int)bottom) / 2);
}

int RRepeatGate(uint32_t now, uint32_t *deadline, uint32_t period) {
    if (*deadline < now) { *deadline += period; return 1; }
    return 0;
}

#include <stdlib.h>
RMoveAction RMoveFilter(int smoothing, uint16_t threshold, uint32_t *last, uint32_t point) {
    int16_t lh = (int16_t)*last, lv = (int16_t)(*last >> 16);
    int16_t ph = (int16_t)point, pv = (int16_t)(point >> 16);
    int same = ph == lh && pv == lv;
    if (!smoothing) {
        if (same) return RMoveDot;
    } else {
        if (same) return RMoveIgnore;
        if (abs(ph - lh) < (int)threshold && abs(pv - lv) < (int)threshold) return RMoveIgnore;
    }
    *last = point;
    return RMoveSegment;
}

void RStoreCorners(uint32_t a, uint32_t b, int16_t out[4]) {
    out[0] = (int16_t)b; out[1] = (int16_t)(b >> 16);   /* +0x13c, +0x13e */
    out[2] = (int16_t)a; out[3] = (int16_t)(a >> 16);   /* +0x138, +0x13a */
}

RFillRect RToolPreviewRect(RFillRect tool, RFillRect view, RFillRect screen) {
    int16_t halfW = (int16_t)((int16_t)(tool.right - tool.left) / 2);
    int16_t halfH = (int16_t)((int16_t)(tool.bottom - tool.top) / 2);
    RFillRect r;
    r.left = (int16_t)((screen.left - halfW) + -2);
    r.top = (int16_t)(((screen.top + 1) - (int16_t)(view.bottom - view.top)) + halfH);
    r.right = (int16_t)(((view.right + screen.right - 1) - view.left) - halfW);
    r.bottom = (int16_t)(screen.bottom + 2 + halfH);
    return r;
}

int RToolFlagSet(uint8_t flagByte) { return flagByte != 0; }
