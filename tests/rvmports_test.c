#include "../src/Engine/RVm.h"
#include <stdio.h>
#include <string.h>
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
#define MEM 0x420000
static uint8_t M[MEM];
static uint32_t r32(uint32_t a) { uint32_t v; if (a > MEM - 4) { fails++; return 0; } memcpy(&v, M + a, 4); return v; }
static int16_t r16(uint32_t a) { int16_t v; if (a > MEM - 2) { fails++; return 0; } memcpy(&v, M + a, 2); return v; }
static void w32(uint32_t a, uint32_t v) { if (a > MEM - 4) { fails++; return; } memcpy(M + a, &v, 4); }
static void w16(uint32_t a, int16_t v) { if (a > MEM - 2) { fails++; return; } memcpy(M + a, &v, 2); }
static void w8(uint32_t a, uint8_t v) { if (a > MEM - 1) { fails++; return; } M[a] = v; }
static const RGuest70 G = {r32, r16, w32, w16, w8};

typedef struct Log { int n; char names[16][40]; uint32_t slot[16]; uint32_t args[16][6]; uint32_t ret; } Log;
static uint32_t cb(void *ctx, const char *name, uint32_t slot, const uint32_t *args, int nargs)
{
    Log *l = ctx;
    if (l->n < 16) {
        snprintf(l->names[l->n], 40, "%s", name ? name : "<virtual>");
        l->slot[l->n] = slot;
        for (int k = 0; k < nargs && k < 6; k++) l->args[l->n][k] = args[k];
    }
    l->n++;
    return l->ret;
}
static void fill(int pattern)
{
    memset(M, 0, MEM);
    if (!pattern) return;
    for (uint32_t a = 0; a + 4 <= MEM; a += 4) w32(a, 0x20000 + (a & 0xff0));
}

int main(void)
{
    /* every row runs on zeroed and on patterned memory without leaving the guest image */
    for (unsigned i = 0; i < kRVmPortCount; i++) {
        const RVmPort *p = &kRVmPorts[i];
        uint32_t params[8];
        for (int pat = 0; pat < 2; pat++) {
            for (int k = 0; k < 8; k++) params[k] = 0x30000 + 0x400 * k;
            fill(pat);
            Log l; memset(&l, 0, sizeof l); l.ret = pat ? 0x30000 : 0;
            RVmRun(&G, p, params, cb, &l);
            for (int k = 0; k < l.n && k < 16; k++) CHECK(l.names[k][0] != 0);
        }
        CHECK(RVmFind(p->address) == p);
    }
    CHECK(RVmFind(0xdeadbeef) == NULL);

    /* a deleting destructor: stores its vtable, releases a held object, then deletes itself */
    {
        const RVmPort *p = RVmFind(0x001aabc8);
        CHECK(p != NULL);
        if (p) {
            uint32_t params[1] = { 0x1000 };
            Log l; memset(&l, 0, sizeof l);
            fill(0); w32(0x1004, 0x2222);
            RVmRun(&G, p, params, cb, &l);
            CHECK(r32(0x1000) == 0x357a68 && l.n == 2 && strcmp(l.names[0], "_CFRelease") == 0 && l.args[0][0] == 0x2222);
            CHECK(strcmp(l.names[1], "operator_delete") == 0 && l.args[1][0] == 0x1000);
            memset(&l, 0, sizeof l); fill(0);
            RVmRun(&G, p, params, cb, &l);
            CHECK(l.n == 1 && strcmp(l.names[0], "operator_delete") == 0);
        }
    }
    /* a singleton getter: creates the object once, then returns it */
    {
        const RVmPort *p = RVmFind(0x001ff062);
        CHECK(p != NULL);
        if (p) {
            Log l; memset(&l, 0, sizeof l); l.ret = 0x5000;
            fill(0);
            CHECK(RVmRun(&G, p, NULL, cb, &l) == 0x5000 && r32(0x37ad00) == 0x5000 && l.n == 2);
            CHECK(strcmp(l.names[0], "operator_new") == 0 && l.args[0][0] == 0xa0 && strcmp(l.names[1], "sub_001feeac") == 0 && l.args[1][0] == 0x5000);
            memset(&l, 0, sizeof l);
            CHECK(RVmRun(&G, p, NULL, cb, &l) == 0x5000 && l.n == 0);
        }
    }
    printf(fails ? "FAILED %d\n" : "OK %u ports\n", fails ? fails : kRVmPortCount);
    return fails != 0;
}
