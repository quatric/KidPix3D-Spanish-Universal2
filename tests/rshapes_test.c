#include "../src/Engine/RShapes.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static int fails, ncalls, nfail, nrel, nvc; static uint32_t lastTarget; static size_t lastBytes; static int lastOff;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
static intptr_t hc(uint32_t t, const intptr_t *a, int n, void *c) { (void)a; (void)n; (void)c; lastTarget = t; ncalls++; return 0; }
static intptr_t hv(void *o, int off, void *c) { (void)o; (void)c; lastOff = off; nvc++; return 0; }
static void hr(void *p, void *c) { (void)p; (void)c; nrel++; }
static void *ha(size_t b, void *c) { (void)c; lastBytes = b; return NULL; }
static void hf(void *c) { (void)c; nfail++; }
int main(void)
{
    unsigned tot = 0;
    for (int f = 0; f < RS_COUNT; f++) {
        unsigned n; const RShapeMember *m = RShapeMembers(f, &n); tot += n;
        for (unsigned i = 1; i < n; i++) CHECK(m[i - 1].addr < m[i].addr);
    }
    CHECK(tot >= 240);
    RShapeHooks h = {hc, hv, hr, ha, hf, NULL};
    unsigned n; const RShapeMember *m = RShapeMembers(RS_ALLOC_MUL, &n);
    CHECK(n >= 60);
    intptr_t p[2] = {0, 3};
    RShapeRun(RS_ALLOC_MUL, &m[0], p, &h); CHECK(lastBytes == (size_t)3 * (size_t)m[0].k[1] && nfail == 0);
    p[1] = (intptr_t)(uint32_t)(m[0].k[0]) + 1; RShapeRun(RS_ALLOC_MUL, &m[0], p, &h); CHECK(nfail == 1);
    m = RShapeMembers(RS_ALLOC_SHIFT, &n); p[1] = 2; RShapeRun(RS_ALLOC_SHIFT, &m[0], p, &h); CHECK(lastBytes == (size_t)2 << m[0].k[1]);
    const RShapeMember *vm; int fam = RShapeFamilyOf(RShapeMembers(RS_VCALL, &n)[0].addr, &vm);
    CHECK(fam == RS_VCALL && vm->k[0] % 4 == 0);
    intptr_t obj[1] = {0}; RShapeRun(RS_VCALL, vm, obj, &h); CHECK(nvc == 1 && lastOff == vm->k[0]);
    m = RShapeMembers(RS_VCALL_GUARDED, &n); RShapeRun(RS_VCALL_GUARDED, &m[0], obj, &h); CHECK(nvc == 1);
    obj[0] = 5; RShapeRun(RS_VCALL_GUARDED, &m[0], obj, &h); CHECK(nvc == 2);
    m = RShapeMembers(RS_FIELD_NE, &n); uint8_t buf[0x100]; memset(buf, 0, sizeof buf);
    intptr_t bp[1] = {(intptr_t)buf}; int32_t c = m[0].k[1]; memcpy(buf + m[0].k[0], &c, 4);
    CHECK(RShapeRun(RS_FIELD_NE, &m[0], bp, &h) == 0); c++; memcpy(buf + m[0].k[0], &c, 4); CHECK(RShapeRun(RS_FIELD_NE, &m[0], bp, &h) == 1);
    m = RShapeMembers(RS_DELETE_THEN_CALL, &n); void *slot = &buf[0]; intptr_t sp[1] = {(intptr_t)&slot};
    RShapeRun(RS_DELETE_THEN_CALL, &m[0], sp, &h); CHECK(nrel == 1 && lastTarget == m[0].callee[0]);
    m = RShapeMembers(RS_PAIR_CALL, &n); int32_t pr[2] = {1, 2}; intptr_t pp[1] = {(intptr_t)pr};
    ncalls = 0; RShapeRun(RS_PAIR_CALL, &m[0], pp, &h); CHECK(ncalls == 1 && lastTarget == m[0].callee[0]);
    CHECK(RShapeFamilyOf(1, NULL) == -1);
    if (!fails) printf("rshapes ok\n");
    return fails != 0;
}
