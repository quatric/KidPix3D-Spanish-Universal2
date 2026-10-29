// Rembrandt::RButton's state machine (`FUN_00033894`, the button message handler) and its draw rule (`FUN_00032a74`), as read from the
// i386 slice; the offsets of the original's fields are noted per member. These are the 0xb8 byte item records of the library panels.
// The bitmap ids per state and the owner calls are the caller's: nothing here draws.
#ifndef RBUTTON_H
#define RBUTTON_H
#include <stdbool.h>

enum { RButtonStateNormal = 0, RButtonStatePressed = 1, RButtonStateOn = 2, RButtonStateLocked = 3 };
enum { RButtonKindPush = 0, RButtonKindToggle = 1, RButtonKindLatch = 2 };
// The button messages 0x2000 to 0x2008 of `FUN_00033894`.
enum { RButtonEnter = 0x2000, RButtonLeave = 0x2001, RButtonClick = 0x2002, RButtonRefresh = 0x2003, RButtonRelease = 0x2004,
       RButtonPress = 0x2005, RButtonForceClick = 0x2006, RButtonLock = 0x2007, RButtonReset = 0x2008 };

typedef struct RButton RButton;
struct RButton {
    int kind;              // +0x80: 0 push, 1 toggle, 2 latch (stays locked after a click); RButtonSetBitmaps derives it as the loader does
    bool hasArt;           // +0x82: the button draws at all
    int state;             // +0x84
    short bitmap[4];       // +0x86 + state * 2: the bitmap id of each state (0 is an error when drawn; a button with no id for the on and
                           // locked states (+0x8a, +0x8c) cannot be clicked on)
    bool on;               // +0x7e
    bool ownerListens;     // the owner at +0x98 exists, its short at +0x166 is non-zero and the listener at +0x9c exists
    void *owner;
    void (*lockOwner)(RButton *b);      // FUN_00072f74 on the owner (when a latch or a lock message locks the button)
    void (*releaseOwner)(RButton *b);   // FUN_00072fb4 on the owner (when the button lets go)
    void (*notify)(RButton *b, int code);   // the owner's message: 0x65 when a click turns it on, 0x66 when a latch locks
    void (*draw)(RButton *b, int bitmapId);
    int drawn;             // draws asked for (the redraw after a changed state), for the tests
};

void RButtonInit(RButton *b, int kind);
// `FUN_00032f20`: takes the four bitmap ids of an MBTN record (its first four big-endian shorts) and derives the kind: an id for the on
// state makes a toggle (1), else an id for the locked state a latch (2), else a push button (0).
void RButtonSetBitmaps(RButton *b, const short ids[4]);
// `FUN_00033894`: handles one message; `redraw` (param_3) draws the button when its state changed. Returns the state.
int RButtonHandle(RButton *b, int message, bool redraw);
// `FUN_00032a74`: draws the bitmap of the current state; returns that id, or 0 (and draws nothing) when the button has no art or the
// id is 0 (the original logs "Error in RButton::Draw invalid bitmap id!").
int RButtonDraw(RButton *b);
#endif
