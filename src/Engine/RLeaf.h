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
#endif
