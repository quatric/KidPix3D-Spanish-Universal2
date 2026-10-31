#include "RShapes.h"
#include <string.h>

#define RSHAPE(name) extern const RShapeMember kRShape_##name[]; extern const unsigned kRShapeCount_##name;
#include "RShapeNames.inc"
#undef RSHAPE

const RShapeMember *RShapeMembers(int family, unsigned *count)
{
    switch (family) {
#define RSHAPE(name) case RS_##name: *count = kRShapeCount_##name; return kRShape_##name;
#include "RShapeNames.inc"
#undef RSHAPE
    default: *count = 0; return 0;
    }
}

const RShapeMember *RShapeFind(int family, uint32_t addr)
{
    unsigned n;
    const RShapeMember *m = RShapeMembers(family, &n);
    unsigned lo = 0, hi = n;
    while (lo < hi) {
        unsigned mid = (lo + hi) / 2;
        if (m[mid].addr < addr) lo = mid + 1; else hi = mid;
    }
    return lo < n && m[lo].addr == addr ? &m[lo] : 0;
}

int RShapeFamilyOf(uint32_t addr, const RShapeMember **member)
{
    for (int f = 0; f < RS_COUNT; f++) {
        const RShapeMember *m = RShapeFind(f, addr);
        if (m) { if (member) *member = m; return f; }
    }
    return -1;
}

static int32_t ld32(const void *p) { int32_t v; memcpy(&v, p, 4); return v; }

intptr_t RShapeRun(int family, const RShapeMember *m, const intptr_t *p, const RShapeHooks *h)
{
    switch (family) {
    case RS_ALLOC_MUL:
    case RS_ALLOC_SHIFT: {
        uint32_t n = (uint32_t)p[1];
        if ((uint32_t)m->k[0] < n) { if (h->fail) h->fail(h->ctx); }
        size_t bytes = family == RS_ALLOC_MUL ? (size_t)(uint32_t)(n * (uint32_t)m->k[1]) : (size_t)(uint32_t)(n << m->k[1]);
        return (intptr_t)(h->alloc ? h->alloc(bytes, h->ctx) : NULL);
    }
    case RS_VCALL:
        return h->vcall((void *)p[0], m->k[0], h->ctx);
    case RS_VCALL_GUARDED:
        return p[0] ? h->vcall((void *)p[0], m->k[1], h->ctx) : 0;
    case RS_VCALL2: {
        void *inner; memcpy(&inner, (const uint8_t *)p[0] + m->k[0], sizeof inner);
        return h->vcall(inner, m->k[1], h->ctx);
    }
    case RS_VCALL_SELF_RET:
        h->vcall((void *)p[0], m->k[0], h->ctx);
        return m->k[1];
    case RS_FIELD_NE:
        return ld32((const uint8_t *)p[0] + m->k[0]) != m->k[1];
    case RS_FIELD_GUARD_CALL:
        if (ld32((const uint8_t *)p[0] + m->k[0]) != m->k[1]) h->call(m->callee[0], NULL, 0, h->ctx);
        return 0;
    case RS_CALL_FIELD_THEN_CALL: {
        intptr_t a[2] = {p[0], ld32((const uint8_t *)p[0] + m->k[0])};
        h->call(m->callee[0], a, 2, h->ctx);
        h->call(m->callee[1], NULL, 0, h->ctx);
        return 0;
    }
    case RS_DELETE_THEN_CALL: {
        void *q; memcpy(&q, (const void *)p[0], sizeof q);
        if (q) h->release(q, h->ctx);
        h->call(m->callee[0], NULL, 0, h->ctx);
        return 0;
    }
    case RS_PAIR_CALL: {
        const int32_t *src = (const int32_t *)p[0];
        intptr_t loc[2] = {src[0], src[1]};
        intptr_t a[2] = {(intptr_t)&loc[1], (intptr_t)&loc[0]};
        h->call(m->callee[0], a, 2, h->ctx);
        return 0;
    }
    default:
        return 0;
    }
}
