// The path tool on the base tool, driven by the tool manager: press, moves and release give one commit with every vertex and the bounds.
#include <stdio.h>
#include "../src/Engine/RPathTool.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
static int commits, n, l, t_, r_, b_, x0, y0, xl, yl;
static void commit(RPathTool *t, void *ctx) { (void)ctx; commits++; n = t->count; l = t->left; t_ = t->top; r_ = t->right; b_ = t->bottom; x0 = t->x[0]; y0 = t->y[0]; xl = t->x[t->count - 1]; yl = t->y[t->count - 1]; }
static void invalidate(RToolMgr *m, int32_t k, const int32_t *r, int32_t e, int32_t f) { (void)m; (void)k; (void)r; (void)e; (void)f; }
static void refresh(RToolMgr *m, int32_t k, const int32_t *r) { (void)m; (void)k; (void)r; }
static void releaseTool(RToolMgr *m) { m->tool = 0; }
static int32_t pt(int x, int y) { return (int32_t)((uint16_t)x | ((uint32_t)y << 16)); }

int main(void)
{
    static RPathTool t;
    RPathToolInit(&t, commit, 0);
    RToolMgr m = {invalidate, refresh, releaseTool, &t.rtool};
    m.active = 1; m.settings[0] = 1;
    RToolMgr_SetArea(&m, 0, 0, 2000, 2000);
    RToolMgr_MouseDown(&m, pt(20, 30), 0);
    CHECK(commits == 0 && t.count == 1);
    RToolMgr_MouseDragged(&m, pt(60, 10));
    RToolMgr_MouseDragged(&m, pt(90, 120));
    RToolMgr_MouseUp(&m, pt(15, 130));
    CHECK(commits == 1 && n == 4 && x0 == 20 && y0 == 30 && xl == 15 && yl == 130);
    CHECK(l == 15 && t_ == 10 && r_ == 90 && b_ == 130);
    // a new press starts a new path; Escape cancels without a commit
    RToolMgr_MouseDown(&m, pt(5, 5), 0);
    CHECK(t.count == 1);
    RToolMgr_KeyDown(&m, pt(5, 5), 0x1b);
    CHECK(commits == 1);
    // the list stops at 1000 vertices
    RToolMgr_MouseDown(&m, pt(0, 0), 0);
    for (int i = 1; i < 1200; i++) RToolMgr_MouseDragged(&m, pt(i, i));
    RToolMgr_MouseUp(&m, pt(1500, 1500));
    CHECK(commits == 2 && n == RPATH_MAX);
    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails != 0;
}
