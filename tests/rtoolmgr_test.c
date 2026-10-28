#include <stdio.h>
#include "../src/Engine/RToolMgr.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

static int clicks, unclicks, released, refreshes, invalidates;
static void click(RTool *t, const void *m) { (void)t; (void)m; clicks++; }
static void unclick(RTool *t, const void *m) { (void)t; (void)m; unclicks++; }
static const int32_t bounds[4] = {1, 2, 3, 4};
static const int32_t *rect(RTool *t) { (void)t; return bounds; }
static void invalidate(RToolMgr *m, int32_t k, const int32_t *r, int32_t e, int32_t f) { (void)m; (void)k; (void)e; (void)f; invalidates += r == bounds; }
static void refresh(RToolMgr *m, int32_t k, const int32_t *r) { (void)m; (void)k; (void)r; refreshes++; }
static void releaseTool(RToolMgr *m) { m->tool = 0; released++; }

static RMessage msg(uint32_t code, const void *data) { RMessage r = {0}; r.code = code; r.data = data; return r; }

int main(void)
{
    int16_t pageFlag = 0;
    RToolMgr m = {invalidate, refresh, releaseTool, 0, {0}, 0, 0, &pageFlag, 0};
    RTool tool = {click, unclick, rect, 0};
    // born: the old tool is released and the new one is current
    RMessage born = msg(kMsgBorn, &tool);
    RToolMgr_HandleMessage(&m, &born);
    CHECK(m.tool == &tool && released == 1);
    // clicks reach the tool; without a tool they are ignored
    RMessage c = msg(kMsgToolClick, 0), u = msg(kMsgToolUnclick, 0);
    RToolMgr_HandleMessage(&m, &c); RToolMgr_HandleMessage(&m, &u);
    CHECK(clicks == 1 && unclicks == 1);
    RMessage first = msg(kMsgToolFirst, 0);
    RToolMgr_HandleMessage(&m, &first);
    CHECK(invalidates == 1 && refreshes == 1);
    // chng copies five settings
    int32_t s[5] = {10, 20, 30, 40, 50};
    RMessage chng = msg(kMsgChange, s);
    RToolMgr_HandleMessage(&m, &chng);
    CHECK(m.settings[0] == 10 && m.settings[4] == 50);
    // acct activates once and raises the page flag; dact refreshes only when something was drawn
    RMessage acct = msg(kMsgAccount, 0), dact = msg(kMsgDeactivate, 0);
    RToolMgr_HandleMessage(&m, &acct);
    CHECK(m.active == 1 && pageFlag == 1);
    RToolMgr_HandleMessage(&m, &dact);
    CHECK(m.active == 0 && pageFlag == 0 && refreshes == 1);
    RToolMgr_HandleMessage(&m, &acct); m.hasStroke = 1; RToolMgr_HandleMessage(&m, &dact);
    CHECK(refreshes == 2 && m.active == 0);
    RToolMgr_HandleMessage(&m, &dact);       // already inactive: nothing happens
    CHECK(refreshes == 2);
    // kild releases the tool; unknown codes do nothing
    RMessage kild = msg(kMsgKild, 0), junk = msg('zzzz', 0);
    RToolMgr_HandleMessage(&m, &kild); RToolMgr_HandleMessage(&m, &junk);
    CHECK(m.tool == 0 && released == 2);
    RToolMgr_HandleMessage(&m, &c);
    CHECK(clicks == 1);
    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails != 0;
}
