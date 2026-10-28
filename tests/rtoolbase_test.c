#include <stdio.h>
#include <string.h>
#include "../src/Engine/RToolBase.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

typedef struct { int n, dx[64], dy[64], saves, restores, recenters, sizeCalls, started, lastIndex; int32_t lastCenter; int drawingDuring; RToolBase *tool; } Log;
static Log L;
static void segment(RToolBase *t, int16_t dx, int16_t dy, void *arg) { (void)t; (void)arg; L.dx[L.n] = dx; L.dy[L.n] = dy; L.n++; }
static void recenter(RToolBase *t, int32_t p) { (void)t; L.recenters++; L.lastCenter = p; }
static void clipSave(RToolBase *t) { L.saves++; L.drawingDuring = t->drawing; }
static void clipRestore(RToolBase *t) { (void)t; L.restores++; }
static void started(RToolBase *t) { (void)t; L.started++; }
static void sizeIndex(RToolBase *t, uint16_t i) { (void)t; L.sizeCalls++; L.lastIndex = i; }

static RToolBaseOps ops;
static void fresh(RToolBase *t, int spacing)
{
    memset(&L, 0, sizeof L);
    RToolBaseInit(t);
    ops = kRToolBaseOps;
    ops.segment = segment; ops.recenter = recenter; ops.clipSave = clipSave; ops.clipRestore = clipRestore;
    t->ops = &ops;
    t->spacing = (uint16_t)spacing;
}
static void totals(int *sx, int *sy) { *sx = *sy = 0; for (int i = 0; i < L.n; i++) { *sx += L.dx[i]; *sy += L.dy[i]; } }

int main(void)
{
    RToolBase t;
    int sx, sy;
    // slot 0: the three sizes
    RToolBaseInit(&t);
    CHECK(t.sizeSmall == 5 && t.sizeMedium == 10 && t.sizeLarge == 20 && t.ops == &kRToolBaseOps);

    // slot 20: a horizontal stroke with spacing 3 gives steps of 3 and the rest
    fresh(&t, 3);
    int16_t a[2] = {0, 0}, b[2] = {10, 0};
    RToolBaseStrokeLine(&t, a, b, 0, 0);
    totals(&sx, &sy);
    CHECK(L.n == 4 && L.dx[0] == 3 && L.dx[1] == 3 && L.dx[2] == 3 && L.dx[3] == 1);
    CHECK(sx == 10 && sy == 0);
    CHECK(L.recenters == 1 && L.lastCenter == 0);
    // the start is handed over packed, x low and y high
    fresh(&t, 5);
    int16_t c[2] = {7, -2}, d[2] = {7, -2};
    RToolBaseStrokeLine(&t, c, d, 0, 0);
    CHECK(L.n == 0 && L.lastCenter == (int32_t)((uint16_t)7 | ((uint32_t)(uint16_t)-2 << 16)));
    // a diagonal with x as the major axis arrives in full
    fresh(&t, 1);
    int16_t e[2] = {0, 0}, f[2] = {6, 3};
    RToolBaseStrokeLine(&t, e, f, 0, 0);
    totals(&sx, &sy);
    CHECK(sx == 6 && sy == 3 && L.n == 6);
    for (int i = 0; i < L.n; i++) CHECK(L.dx[i] == 1 && (L.dy[i] == 0 || L.dy[i] == 1));
    // backwards
    fresh(&t, 4);
    int16_t g[2] = {10, 5}, h[2] = {0, 2};
    RToolBaseStrokeLine(&t, g, h, 0, 0);
    totals(&sx, &sy);
    CHECK(sx == -10 && sy == -3 && L.dx[0] == -4);
    // y major
    fresh(&t, 1);
    int16_t i0[2] = {0, 0}, i1[2] = {2, 9};
    RToolBaseStrokeLine(&t, i0, i1, 0, 0);
    totals(&sx, &sy);
    CHECK(sx == 2 && sy == 9 && L.n == 9);
    // a stroke of no length makes no segment
    fresh(&t, 1);
    int16_t z[2] = {4, 4};
    RToolBaseStrokeLine(&t, z, z, 0, 0);
    CHECK(L.n == 0);
    // wrapping in the clip swap
    fresh(&t, 2);
    RToolBaseStrokeLine(&t, a, b, 0, 1);
    CHECK(L.saves == 1 && L.restores == 1 && L.drawingDuring == 1 && t.drawing == 0);
    fresh(&t, 2);
    RToolBaseStrokeLine(&t, a, b, 0, 0);
    CHECK(L.saves == 0 && L.restores == 0);

    // slot 8: a stroke start, once
    fresh(&t, 1);
    ops.setSizeIndex = sizeIndex; ops.started = started;
    float settings[5] = {3.9f, 11, 12, 13, 14};
    CHECK(RToolBaseBegin(&t, 77, settings));
    CHECK(t.active == 1 && t.startArg == 77 && t.params[0] == 3 && t.params[4] == 14);
    CHECK(L.sizeCalls == 1 && L.lastIndex == 2 && L.started == 1);
    CHECK(!RToolBaseBegin(&t, 1, settings) && L.started == 1 && t.startArg == 77);

    // slot 13: an index below 3 sets the pen size, others are ignored
    RToolBaseInit(&t);
    t.ops->setSizeIndex(&t, 2);
    CHECK(t.penSize == 2);
    t.ops->setSizeIndex(&t, 5);
    CHECK(t.penSize == 2);

    // slot 9: a point becomes a segment (x, y)
    fresh(&t, 1);
    t.ops->pointMoved(&t, (int32_t)((uint16_t)(int16_t)-5 | ((uint32_t)9 << 16)), 0);
    CHECK(L.n == 1 && L.dx[0] == -5 && L.dy[0] == 9);

    // slot 21: the centre moves to the point
    RToolBaseInit(&t);
    t.left = 10; t.top = 20; t.right = 30; t.bottom = 50;       // centre (20, 35)
    RToolBaseRecenter(&t, (int32_t)((uint16_t)100 | ((uint32_t)200 << 16)));
    CHECK(t.left == 90 && t.right == 110 && t.top == 185 && t.bottom == 215);

    // slot 37: scaled pen size and its ceiling
    RToolBaseSetPenSize(&t, 7, 1.5f);
    CHECK(t.penSize == 7 && t.penScaled == 10.5f && t.penCeil == 11);

    // FUN_0013b262: the dirty rectangle grows by the tool's rectangle and a pixel
    RToolBaseInit(&t);
    t.left = 10; t.top = 20; t.right = 30; t.bottom = 40;
    int16_t dirty[4] = {50, 50, 0, 0};
    RToolBaseGrowDirty(&t, dirty);
    CHECK(dirty[0] == 9 && dirty[1] == 19 && dirty[2] == 31 && dirty[3] == 41);
    int16_t wide[4] = {0, 0, 100, 100};
    RToolBaseGrowDirty(&t, wide);
    CHECK(wide[0] == 0 && wide[1] == 0 && wide[2] == 100 && wide[3] == 100);

    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails != 0;
}
