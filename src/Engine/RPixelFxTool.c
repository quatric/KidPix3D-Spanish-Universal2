#include <stdlib.h>
#include <string.h>
#include "RPixelFxTool.h"

static RPixelFxTool *self(RToolBase *b) { return (RPixelFxTool *)b; }

static void apply(RPixelFxTool *t)
{
    long r = t->radius;
    for (long y = t->y - r; y <= t->y + r; y++) {
        for (long x = t->x - r; x <= t->x + r; x++) {
            if (x < 0 || y < 0 || x >= t->width || y >= t->height || (x - t->x) * (x - t->x) + (y - t->y) * (y - t->y) > r * r) continue;
            uint8_t *px = t->pixels + (size_t)y * t->rowBytes + (size_t)x * 4;
            if (px[3] == 0 || t->touched[y * t->width + x]) continue;
            t->touched[y * t->width + x] = 1;
            // premultiplied: undo the alpha, apply the effect, redo it
            uint8_t red = (uint8_t)(px[0] * 255 / px[3]), green = (uint8_t)(px[1] * 255 / px[3]), blue = (uint8_t)(px[2] * 255 / px[3]);
            KPApplyEffect(t->effect, t->alternate, &red, &green, &blue);
            px[0] = (uint8_t)(red * px[3] / 255);
            px[1] = (uint8_t)(green * px[3] / 255);
            px[2] = (uint8_t)(blue * px[3] / 255);
        }
    }
}

static void segment(RToolBase *b, int16_t dx, int16_t dy, void *arg)
{
    (void)arg;
    RPixelFxTool *t = self(b);
    t->x += dx;
    t->y += dy;
    apply(t);
}

static void pointMoved(RToolBase *b, int32_t point, void *arg)
{
    int16_t from[2] = {b->lastX, b->lastY}, to[2] = {(int16_t)point, (int16_t)(point >> 16)};
    RToolBaseStrokeLine(b, from, to, arg, 0);
}

static void started(RToolBase *b)
{
    RPixelFxTool *t = self(b);
    t->x = b->lastX;
    t->y = b->lastY;
    memset(t->touched, 0, (size_t)t->width * (size_t)t->height);
    apply(t);
}

static RToolBase *baseOf(RTool *r) { return (RToolBase *)r->userData; }
static bool wants(RTool *r) { (void)r; return true; }
static void begin(RTool *r, int32_t p, void *port, const int32_t s[5])
{
    (void)port;
    float f[5];
    for (int i = 0; i < 5; i++) f[i] = (float)s[i];
    RToolBaseBegin(baseOf(r), p, f);
}
static void moved(RTool *r, int32_t p, void *port) { RToolBaseMoveTo(baseOf(r), p, port); }
static void updateSound(RTool *r, int32_t p) { RToolBaseUpdateSounds(baseOf(r), p); }
static bool end(RTool *r, int32_t p, void *port)
{
    RToolBaseMoveTo(baseOf(r), p, port);
    baseOf(r)->active = 0;
    return true;
}
static void cancel(RTool *r, int32_t p, void *port) { (void)p; (void)port; baseOf(r)->active = 0; }

void RPixelFxToolInit(RPixelFxTool *t, KPEffect effect, int alternate, int radius, uint8_t *pixels, int width, int height, size_t rowBytes)
{
    memset(t, 0, sizeof *t);
    RToolBaseInit(&t->base);
    static RToolBaseOps ops;
    ops = kRToolBaseOps;
    ops.segment = segment;
    ops.pointMoved = pointMoved;
    ops.started = started;
    t->base.ops = &ops;
    t->base.spacing = radius / 2 > 1 ? (uint16_t)(radius / 2) : 1;
    t->effect = effect; t->alternate = alternate; t->radius = radius;
    t->pixels = pixels; t->width = width; t->height = height; t->rowBytes = rowBytes;
    t->touched = calloc((size_t)width * (size_t)height, 1);
    t->rtool.userData = &t->base;
    t->rtool.wantsStroke = wants;
    t->rtool.begin = begin;
    t->rtool.moved = moved;
    t->rtool.updateSound = updateSound;
    t->rtool.end = end;
    t->rtool.cancel = cancel;
}

void RPixelFxToolFree(RPixelFxTool *t)
{
    free(t->touched);
    t->touched = NULL;
}
