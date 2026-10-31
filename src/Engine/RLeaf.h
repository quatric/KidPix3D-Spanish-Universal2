#ifndef RLEAF_H
#define RLEAF_H
#include <stdint.h>
#include <stddef.h>

/* Small self-contained functions of the i386 engine (no calls out), ported together.
   Each comment names the decompiled function(s) it reproduces; identical copies of one
   template instantiation share one port. */

/* Bounds-checked element read of a vector (begin..end pointers): FUN_0002bb78, FUN_0002f1aa
   (32-bit), FUN_0008cea4 (16-bit). Out of range, or a negative index, gives 0. */
uint32_t RVecGet32(const uint32_t *begin, const uint32_t *end, int16_t index);
uint16_t RVecGet16(const uint16_t *begin, const uint16_t *end, int16_t index);

/* std::copy/copy_backward of trivially copyable records:
   forward 12-byte: FUN_00140f78, FUN_00189efe, FUN_00208784 (the last by count of records);
   forward 8-byte: FUN_0021118e; backward 8-byte: FUN_0021115a; backward 12-byte: FUN_00208748;
   backward 3-byte: FUN_0020e94e. They return the new destination pointer. A NULL destination in
   the first two is skipped but still advanced, as in the original. */
uint32_t *RCopy12(const uint32_t *first, const uint32_t *last, uint32_t *dst);
uint32_t *RCopy8(const uint32_t *first, const uint32_t *last, uint32_t *dst);
uint32_t *RCopyBack8(const uint32_t *first, const uint32_t *last, uint32_t *dstEnd);
uint32_t *RCopyBack12(const uint32_t *first, const uint32_t *last, uint32_t *dstEnd);
uint8_t *RCopyBack3(const uint8_t *first, const uint8_t *last, uint8_t *dstEnd);

/* FUN_002540f2: 16.16 fixed point multiply done in doubles, truncating. */
int RFixedMul16(int a, int b);
/* FUN_0001c6cc: the three bytes at +0x113.. are the complement of those at +0x110... */
void RInvertRGB3(const uint8_t in[3], uint8_t out[3]);
/* FUN_0017eb22: point inside a rect record whose id is not -1 (half open on right/bottom). */
int RPointInRecord(int16_t id, int16_t left, int16_t top, int16_t right, int16_t bottom, const int16_t pt[2]);
/* FUN_00242a9c: byte swap four 16-bit values. */
void RSwap4x16(const uint16_t in[4], uint16_t out[4]);
/* FUN_0023e0a8: compare three-word keys, returns the difference of the first differing word,
   0 when equal or either is NULL. */
int RCompareTriple(const int *a, const int *b);
/* FUN_001d82ba, FUN_001d844d: upper bound over an array of pointers to uint32 keys. */
const uint32_t *const *RUpperBound(const uint32_t *const *first, const uint32_t *const *last, const uint32_t *key);
/* FUN_00083144: clamp to a limit and say whether it was clamped. */
void RClampToLimit(int16_t limit, int16_t value, int16_t *out, int16_t *clamped);
/* FUN_00122636: 254 when there is no unit, otherwise unit * 254. */
float RUnitScale254(int16_t unit);
/* FUN_000d786e, FUN_000eaae4, FUN_000edbae, FUN_000f8b24: splits a count into tens and units. */
void RSplitTens(uint32_t count, int16_t *tens, int16_t *units);
/* FUN_0026711c: three way compare of two unsigned values: -1 less, 0 equal, 1 greater. */
int RCompareUnsigned(uint32_t a, uint32_t b);
/* FUN_00141ae0: the shorts at +4 (returned high) and +6 (returned low) of entry `index`, or 0, 0. */
void RPairAt(const int16_t *pairs, int16_t count, int16_t index, int16_t *hi, int16_t *lo);
/* FUN_0007f5f2: picks one of two handles by a mode id (0x1975 or 0x1976); anything else is false. */
int RHasHandleForMode(int16_t mode, const void *h1975, const void *h1976);
/* FUN_000880e0: handle choice with the +0x118 override flag. */
const void *RPickHandle(const void *primary, const void *secondary, int16_t override_);
/* FUN_0008bffa: moves top and bottom by (target - top + rowHeight * row). */
void RRowShift(int16_t *top, int16_t *bottom, int16_t rowHeight, int16_t row, int16_t target);
/* FUN_00257194: key lookup in a table of (key, value) pairs sorted descending; returns the
   value or `fallback` when the key is absent. */
uint32_t RLookupDescending(const uint32_t *pairs, int16_t count, uint32_t key, uint32_t fallback);
/* FUN_0009a902: maps a four-character type code to the thumbnail kind: 'tSFW', 't3DA', 'tBMP' and
   'tWAV' give 'tTHM', 'tTXT' gives 'tATX', anything else 0. */
uint32_t RThumbKindFor(uint32_t type);
/* FUN_0014c958: renders a four-character code as printable text (bytes below 0x20, 0x7f or
   above 0xd8 become '.'). The low byte goes to the last character; with `reversed` zero only two
   characters are written (out[1], out[0]) and the string ends after them, as in the original. */
void RFourCCText(uint32_t code, int16_t reversed, char out[5]);
/* FUN_000c0d2e / FUN_000c0e56: unpack a packed attribute word. */
uint32_t RUnpackAttr(uint32_t v, uint16_t *hi, uint16_t *mid, uint16_t *low2, uint16_t *low8);
/* FUN_0016e614: distance from point (x=param_4 or so) to the line y = m*x + b; arguments are
   (offset, slope, x, y) in the order of the decompile. */
double RLineDistance(double offset, double slope, float x, float y);
/* FUN_0016be1a: slope and intercept of the line through two points (x1,y1),(x2,y2) given in
   the decompile's argument order (p2,p3,p4,p5). */
void RLineFromPoints(float p2, float p3, float p4, float p5, float *slope, float *intercept);
/* Dialog key handlers: FUN_00053926, FUN_0007714c, FUN_000918fe, FUN_0002580a (char form) and
   FUN_000257b4, FUN_00053a56, FUN_0007726e, FUN_0009194c (int form, also accepting 3 as enter).
   Return the command to send: 0x574 (OK) for return/enter, 0x573 (Cancel) for escape, else 0. */
int RDialogKeyCommand(int key, int acceptEnter3);
/* FUN_00243640: offsets a region record: the bounding rect at +4 and `count` rects (8 bytes each)
   starting at +0x10, by (dx, dy). Rect order is left, top, right, bottom. */
void RRegionOffset(int16_t box[4], int16_t (*rects)[4], uint16_t count, int16_t dx, int16_t dy);
/* FUN_00272406 / FUN_00275101: byte swaps the 28-byte big-endian header into native order. */
void RSwapHeader28(uint8_t h[28]);
/* FUN_002037a4: sample size in bytes for a format code: 'fl64' 8, 'in24' 3, 'in32', 'fl32', and
   the reversed '32ni' give 4, otherwise fallbackBits / 8. */
uint32_t RBytesPerSample(uint32_t format, int16_t fallbackBits);
/* FUN_0001acfc / FUN_0001b746: start pointer of a stride walk; negative strides begin at the end. */
int32_t RWalkStart(int32_t base, int32_t stride, int16_t a, int16_t b);
/* FUN_001d82f6 / FUN_001d8489: lower bound over an array of pointers to uint32 keys. */
const uint32_t *const *RLowerBound(const uint32_t *const *first, const uint32_t *const *last, const uint32_t *key);
/* FUN_001aeaa2: reads two big-endian shorts when at least 4 bytes are available. */
int RReadBE16x2(const uint8_t *src, uint32_t avail, uint16_t out[2], uint32_t *consumed);
/* FUN_001aee72: reads a big-endian short then a big-endian long when more than 5 bytes remain;
   updates the remaining and consumed counters. */
int RReadBE16Then32(const uint8_t *src, uint32_t *avail, uint16_t *s, uint32_t *l, int *consumed);
/* FUN_001494e0: four big-endian shorts. Returns the pointer after them. */
const uint8_t *RReadBE16x4(const uint8_t *src, uint16_t out[4]);
/* FUN_0008b536: row number of the middle of a rect relative to the list top. */
int16_t RRowOfMiddle(int16_t top, int16_t bottom, int16_t listTop, int16_t rowHeight);
#endif
