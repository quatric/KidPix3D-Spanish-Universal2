// RCurve (FUN_0013358e, FUN_001337c4) and the timing record text of RGeometry (FUN_0009f100).
#include <stdio.h>
#include <string.h>
#include <math.h>
#include <stdlib.h>
#include "../src/Engine/RCurve.h"
#include "../src/Engine/RGeometry.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
typedef struct { int n; short x[512], y[512], ex, ey; } Path;
static void seg(void *ctx, short x0, short y0, short x1, short y1)
{
    Path *p = ctx;
    if (p->n && (p->ex != x0 || p->ey != y0)) p->n = -1000;      // pieces must join (the truncation is of the same value)
    if (p->n >= 0 && p->n < 512) { p->x[p->n] = x1; p->y[p->n] = y1; p->n++; }
    p->ex = x1; p->ey = y1;
}

int main(void)
{
    static Path a, b;
    // a straight, flat piece (tangents under the tolerance) is one segment, truncated to 16 bit
    RCurveFlatten(1.9f, 2.9f, 10.5f, 4.5f, 0.1f, 0.1f, 0.1f, 0.1f, 1.0f, seg, &a);
    CHECK(a.n == 1 && a.x[0] == 10 && a.y[0] == 4);
    // a large tangent splits: more pieces, ending at the end point, every piece within the tolerance
    memset(&a, 0, sizeof a);
    RCurveFlatten(0, 0, 100, 0, 0, 80, 0, 80, 1.0f, seg, &a);
    CHECK(a.n > 4 && a.x[a.n - 1] == 100 && a.y[a.n - 1] == 0);
    int up = 0; for (int i = 0; i < a.n; i++) if (a.y[i] > 10) up = 1;
    CHECK(up);                                                    // it bulges away from the chord
    // a smaller tolerance gives at least as many pieces
    memset(&b, 0, sizeof b);
    RCurveFlatten(0, 0, 100, 0, 0, 80, 0, 80, 0.2f, seg, &b);
    CHECK(b.n >= a.n);
    // four collinear equally spaced points make a straight line from the first to the second point of the array
    float line[9] = {0, 0, 30, 30, 10, 10, 20, 20, 1.0f};
    memset(&a, 0, sizeof a);
    RCurveFromPoints(line, seg, &a);
    CHECK(a.n >= 1 && a.x[a.n - 1] == 30 && a.y[a.n - 1] == 30);
    for (int i = 0; i < a.n; i++) CHECK(abs(a.x[i] - a.y[i]) <= 1);

    RTimingRecord r = {7, 9, 30, 5, 12.34f, 3, 8};
    char s[96];
    int n = RFormatTimingRecord(&r, s, sizeof s);
    CHECK(strcmp(s, "7,9,12,3,4,5,8,12.3,30,5") == 0 && n == (int)strlen(s));
    RTimingRecord q = {1, 2, 20, 4, -3.0f, 0x1ff, 6};
    RFormatTimingRecord(&q, s, sizeof s);
    CHECK(strcmp(s, "1,2,1,255,20,4,6,-3.0,20,4") == 0);
    printf(fails ? "%d failed\n" : "all passed\n", fails);
    return fails != 0;
}
