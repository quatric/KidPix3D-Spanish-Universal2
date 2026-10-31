#ifndef RLEAF3_H
#define RLEAF3_H
#include <stdint.h>
#include <stddef.h>

/* Third batch of small call-free engine functions (see RLeaf.h, RLeaf2.h). */

/* FUN_0000a648: drops one reference of a {short count; void *data} block held through *slot; at 0 frees data and the block and clears *slot. */
typedef struct RShortRef { int16_t count; void *data; } RShortRef;
void RShortRefRelease(RShortRef **slot);

/* FUN_0000bb4a: parses "%f,%f,%u,%f," into {float a; float b; uint16 n; float c}; the record is only written when all four values parse. Always returns 0. */
typedef struct RFloatTuple { float a, b; uint16_t n; float c; } RFloatTuple;
int RParseFloatTuple(RFloatTuple *out, const char *text);

/* The velocity limiters of three tool classes (FUN_000181ce, FUN_0001a858, FUN_0001c2e4). vx,vy are the velocity (+0x1fc, +0x200), max the limit (+0x204);
   speed (+0x1f8) and angle (+0x1f4) are recomputed. They do nothing when the velocity is 0. */
typedef struct RVelocity { float angle, speed, vx, vy, max; } RVelocity;
/* FUN_000181ce: speed' = sqrt(speed * max); the vector is rescaled to speed' only when speed' < max. */
void RVelocityLimitSqrt(RVelocity *v);
/* FUN_0001a858: when speed < max, speed' = speed^2 / max and the vector is rescaled to it. */
void RVelocityLimitSquare(RVelocity *v);
/* FUN_0001c2e4: turns the angle by (sqrt(speed*max)/speed) * pi / (6 / n) towards counter-clockwise (ccw == 0) or clockwise, keeps the speed. */
void RVelocityTurn(RVelocity *v, int16_t n, int16_t cw);

/* FUN_0001e1fe: sets a state byte (+0x1b) from a command: 0 clears it, -1 or -2 flips it, anything else leaves it. When it changed `changed` is called.
   Returns 0x81 when the byte is set after the call, 0 when it is clear. */
uint8_t RToggleFlag(uint8_t *flag, int16_t command, void (*changed)(void *ctx), void *ctx);

/* FUN_0002aaa8: the median of three values for std::__median, `less` compares the dereferenced values; returns the pointer holding the median. */
typedef int (*RLessValue)(uint32_t a, uint32_t b);
uint32_t *RMedianOf3(uint32_t *a, uint32_t *b, uint32_t *c, RLessValue less);

/* FUN_00026f58, FUN_00026fe4, FUN_00027070: send an otherwise zeroed event record with code 0xf3, 0xf2 and 0xf1 (the code is the second and the last field, the short
   after the first is -1) through the object's send slot (vtable +8, second argument 0). */
typedef struct RCodeEvent {
    uint32_t zero0; int16_t minus1; uint32_t code; uint8_t b[3]; uint16_t s0, s1; uint32_t w[3]; uint16_t s2, s3; uint32_t codeEnd;
} RCodeEvent;
void RSendCodeEvent(uint32_t code, void (*send)(void *ctx, const RCodeEvent *ev), void *ctx);
#endif
