#include "RRandom.h"
#include <stdlib.h>

void RRandomPoolInit(RRandomPool *p, float *storage, size_t count)
{
    p->values = storage;
    p->count = count;
    p->scale = RRANDOM_SCALE;
    p->source = 0;
}

float RRandomNext(RRandomPool *p)
{
    if (p->count == 0) return (float)((double)(p->source ? p->source() : random()) * p->scale);
    return p->values[--p->count];
}

int RRandomRange(RRandomPool *p, int lo, int hi)
{
    float r = RRandomNext(p);
    return (int)((float)(hi - lo) * r + 0.5f) + lo;
}
