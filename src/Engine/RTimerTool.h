// Tools that work on the page's timer while the button is down (the spiral, the particle emitter, the touchless brushes) as a subclass of
// RToolBase: the press calls `start` with the point, every tick of the page calls `tick` while the stroke lasts, and the release calls
// `stop`. What a tick paints stays with the host.
#ifndef RTIMERTOOL_H
#define RTIMERTOOL_H
#include "RToolBase.h"
#include "RToolMgr.h"

typedef struct RTimerTool {
    RToolBase base;                  // first
    void (*start)(void *context, int x, int y);
    void (*tick)(void *context);
    void (*stop)(void *context);
    void *context;
    RTool rtool;
} RTimerTool;

void RTimerToolInit(RTimerTool *tool, void (*start)(void *, int, int), void (*tick)(void *), void (*stop)(void *), void *context);
#endif
