#include "RVm.h"

static uint32_t readw(const RGuest70 *g, uint32_t a, int w)
{
    int sg = w & 16;
    switch (w & 15) {
    case 1: {
        uint32_t b = (g->rd32(a & ~3u) >> ((a & 3u) * 8)) & 0xff;
        return sg ? (uint32_t)(int32_t)(int8_t)b : b;
    }
    case 2: {
        int16_t s = g->rd16(a);
        return sg ? (uint32_t)(int32_t)s : (uint32_t)(uint16_t)s;
    }
    default:
        return g->rd32(a);
    }
}
static void writew(const RGuest70 *g, uint32_t a, int w, uint32_t v)
{
    switch (w & 15) {
    case 1: g->wr8(a, (uint8_t)v); break;
    case 2: g->wr16(a, (int16_t)v); break;
    default: g->wr32(a, v);
    }
}

static uint32_t eval(const RGuest70 *g, const RVmArg *a, const uint32_t *params, const uint32_t *tmp)
{
    switch (a->kind) {
    case 0: return a->x;
    case 1: return params[a->x];
    case 2: return readw(g, params[a->x] + a->y, a->w);
    case 3: return readw(g, a->x, a->w);
    case 4: return a->x;
    case 5: {
        uint32_t b = g->rd32(a->x);
        if (a->w == 1) b = g->rd32(b);
        return b + a->y;
    }
    case 6: return params[a->x] + a->y;
    case 7: return tmp[a->x];
    case 9: return readw(g, tmp[a->x] + a->y, a->w);
    case 10: return tmp[a->x] + a->y;
    default: return 0;
    }
}

static int test(int cmp, uint32_t a, uint32_t b)
{
    int32_t x = (int32_t)a, y = (int32_t)b;
    switch (cmp) {
    case RVM_NE: return a != b;
    case RVM_EQ: return a == b;
    case RVM_LT: return x < y;
    case RVM_LE: return x <= y;
    case RVM_GT: return x > y;
    default: return x >= y;
    }
}

uint32_t RVmRun(const RGuest70 *g, const RVmPort *port, const uint32_t *params, RVmCall call, void *ctx)
{
    uint32_t tmp[16] = {0};
    int pc = 0;
    while (pc < port->nops) {
        const RVmOp *o = &port->ops[pc];
        switch (o->op) {
        case RVM_STORE: {
            uint32_t v = eval(g, &o->b, params, tmp);
            switch (o->a.kind) {
            case 2: writew(g, params[o->a.x] + o->a.y, o->a.w, v); break;
            case 3: writew(g, o->a.x, o->a.w, v); break;
            case 7: tmp[o->a.x] = v; break;
            case 9: writew(g, tmp[o->a.x] + o->a.y, o->a.w, v); break;
            default: break;
            }
            pc++;
            break;
        }
        case RVM_IF:
            pc += test(o->cmp, eval(g, &o->a, params, tmp), eval(g, &o->b, params, tmp)) ? 1 : 1 + o->skip;
            break;
        case RVM_ELSE:
            pc += 1 + o->skip;
            break;
        case RVM_CALL:
        case RVM_VCALL: {
            uint32_t args[6];
            for (int k = 0; k < o->nargs; k++) args[k] = eval(g, &o->args[k], params, tmp);
            uint32_t r = o->op == RVM_CALL ? call(ctx, o->name, 0, args, o->nargs) : call(ctx, NULL, o->slot, args, o->nargs);
            if (o->dst >= 0) tmp[o->dst] = r;
            pc++;
            break;
        }
        default:
            return eval(g, &o->a, params, tmp);
        }
    }
    return 0;
}

const RVmPort *RVmFind(uint32_t address)
{
    for (unsigned i = 0; i < kRVmPortCount; i++)
        if (kRVmPorts[i].address == address) return &kRVmPorts[i];
    return NULL;
}
