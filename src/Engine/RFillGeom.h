#ifndef RFILLGEOM_H
#define RFILLGEOM_H
#include <stdint.h>

/* Shared pure helpers of the RFill family (RFill 0x353268, RSolidFill 0x354b08, RPatternFill,
   RGradientFill). */
typedef struct { int16_t left, top, right, bottom; } RFillRect;

/* Serialised size returned by slots 0x14 and 0x18 (FUN_0012eb1a / FUN_0012eaca). */
enum { RFillRecordSize = 0x378 };

/* FUN_0012ece8: the template rect (globals 0x37a6c0..c7) is moved so its centre sits on the
   packed point (v << 16 | h); halves use C integer division like the original. */
RFillRect RFillCentre(RFillRect templateRect, uint32_t packedPoint);

/* FUN_00135f1e: splits a packed point into the two shorts stored at +0x114 and +0x116. */
void RFillSplitPoint(uint32_t packed, int16_t *h, int16_t *v);

/* RGradientFill (0x353968) FUN_0013198a: a gradient holds up to 8 stops of 6 bytes (a 32-bit
   colour part and a 16-bit part). Copies them into the render record and stores count-1 at +0x1c.
   Returns the number copied, 0 when the source has 9 or more stops (the original skips). */
typedef struct { uint32_t a; uint16_t b; } RGradientStop;
int RGradientCopyStops(const RGradientStop *src, unsigned count, RGradientStop *dst, int16_t *lastIndex);

/* FUN_001318b6: the two rects at +0x110/+0x114 are the rect pair at +0x6c/+0x70 moved so the
   first rect's top-left becomes the origin. */
void RFillOriginShift(RFillRect *a, RFillRect *b);
#endif
