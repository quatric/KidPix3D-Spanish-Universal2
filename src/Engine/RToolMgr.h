// Reconstruction of the engine's tool manager message handler (FUN_0013e5d8, vtable of RToolMgr).
// The engine is message driven: the page hands the manager a message whose code is a four-character
// constant at +8 and whose data pointer is at +0x1c. Fields are named after what the handler does with
// them; offsets in the original i386 layout are noted.
#ifndef RTOOLMGR_H
#define RTOOLMGR_H
#include <stdint.h>
#include <stdbool.h>

enum {
    kMsgChange     = 'chng',   // 5 words copied into the manager's settings (+0x24...+0x34)
    kMsgBorn       = 'born',   // a tool was created: kill the old one, make this one current (+0x20)
    kMsgKild       = 'kild',   // the current tool went away
    kMsgAccount    = 'acct',   // activate (also codes 0x535)
    kMsgActivate   = 0x535,
    kMsgDeactivate = 'dact',   // deactivate (also code 0x10a)
    kMsgDeactivate2= 0x10a,
    kMsgToolClick  = 'tclk',   // forward to the current tool's click handler (vtable +0x70)
    kMsgToolUnclick= 'tulk',   // forward to the current tool's release handler (vtable +0x74)
    kMsgToolFirst  = 'tfst',   // first click: refresh the display from the tool's rect (vtable +0x38) twice
};

typedef struct RTool RTool;
struct RTool {
    void (*click)(RTool *self, const void *message);      // vtable +0x70
    void (*unclick)(RTool *self, const void *message);    // vtable +0x74
    const int32_t *(*rect)(RTool *self);                  // vtable +0x38: the tool's current bounds (4 words)
    void *userData;
};

typedef struct {
    uint32_t reserved0, reserved1;
    uint32_t code;          // +8
    uint32_t reserved3, reserved4, reserved5, reserved6;
    const void *data;       // +0x1c
} RMessage;

typedef struct RToolMgr RToolMgr;
struct RToolMgr {
    // virtual calls the handler makes on itself and on the page (vtable +0x10, +0x14)
    void (*invalidate)(RToolMgr *self, int32_t kind, const int32_t *rect, int32_t extra, int32_t flag);
    void (*refresh)(RToolMgr *self, int32_t kind, const int32_t *rect);
    void (*releaseTool)(RToolMgr *self);                  // FUN_0013dfdc: drop the current tool
    RTool *tool;            // +0x20
    int32_t settings[5];    // +0x24...+0x34
    int16_t hasStroke;      // +0x1c (index 7): something has been drawn since activation
    int16_t active;         // +0x5c (index 0x17)
    int16_t *pageActive;    // the page's own "tool active" flag (FUN_0000fb2c), may be NULL
    void *userData;
};

void RToolMgr_HandleMessage(RToolMgr *mgr, const RMessage *msg);
#endif
