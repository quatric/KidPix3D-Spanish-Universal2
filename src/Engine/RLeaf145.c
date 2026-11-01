#include "RLeaf145.h"

float RPlayerSlotFloat(const RGuest70 *g, uint32_t self, RDoubleVcall145 vcall)
{
    uint32_t p = g->rd32(self + 4);
    return (float)vcall(p, 0x10);
}

float RPlayerFnFloat(const RGuest70 *g, uint32_t self, RDoubleCall111 fn)
{
    return (float)fn(g->rd32(self + 4));
}
