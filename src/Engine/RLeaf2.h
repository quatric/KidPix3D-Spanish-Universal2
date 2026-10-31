#ifndef RLEAF2_H
#define RLEAF2_H
#include <stdint.h>
#include <stddef.h>

/* Second batch of call-free engine functions (see RLeaf.h). */

/* FUN_001aea52: reads two big-endian shorts when at least 4 bytes remain and the first raw
   (unswapped) short is above 11. Returns 0 otherwise. */
int RReadBE16x2Checked(const uint8_t *src, uint32_t avail, uint16_t out[2], uint32_t *consumed);
/* FUN_001aeeb6: as RReadBE16Then32 but with a tag: stores a short and a long and sets tag 0xb. */
int RReadBE16Then32Tagged(uint16_t *tag, const uint8_t *src, uint32_t *avail, uint16_t *s, uint32_t *l, int *consumed);

/* FUN_00016cd4: next position of a stride walk; a negative stride walks from the far end. */
int32_t RWalkNext(int32_t base, int32_t stride, int16_t a, int16_t b);
/* FUN_0016dc64: Euclidean distance of two points, 0.0001 when they coincide. */
double RPointDistance(float x1, float y1, float x2, float y2);

/* Scale/offset float mappings: FUN_0000dd20 and FUN_0000dd76 map a float rect (x, y, w, h);
   FUN_0000def0 and FUN_0000df48 map a short point with rounding. sx,sy scale; ox,oy offset. */
void RMapRectF(float sx, float sy, float ox, float oy, const float in[4], float out[4]);
uint32_t RMapPointRound(float sx, float sy, float ox, float oy, const int16_t pt[2]);

/* std::copy / copy_backward of fixed-size records: FUN_00208378 (forward 32), FUN_00208322
   (backward 32), FUN_0020df9e (backward 20), FUN_0020a4f2 (backward 24). */
uint32_t *RCopyWords(const uint32_t *first, const uint32_t *last, uint32_t *dst, size_t recordWords);
uint32_t *RCopyWordsBack(const uint32_t *first, const uint32_t *last, uint32_t *dstEnd, size_t recordWords);

/* FUN_00275224: swaps a 20-byte big-endian header (four longs then two shorts at +0x10, +0x12)
   into out; returns 0x14 or 0 when src/dst are NULL or avail < 0x14. */
uint32_t RSwapHeader20(const uint8_t *src, uint8_t *dst, uint32_t avail);
/* FUN_0027336a: copies six words, reversing the three pairs when order == -1. */
void RCopyPairs3(const uint32_t in[6], uint32_t out[6], int order);
/* FUN_001d9b80: stores bytes as float fractions and returns the new flags (flags | 2). */
uint32_t RColorBytesToFloat(const uint8_t rgba[4], float out[4], uint32_t flags);
/* FUN_0023b17c: swaps the 16-bit halves of two packed words. */
void RSwapHalves2(uint32_t a, uint32_t b, uint32_t out[2]);
/* FUN_00062694: size (w, h) of a rect, with (0x1a, 0x1a) when either is zero. */
void RSizeOrDefault(int16_t left, int16_t top, int16_t right, int16_t bottom, int16_t *w, int16_t *h);
/* FUN_001e34a4: value of a counted selector: 0 uses the explicit count, 0x10000 counts the set
   bits of the mask, anything else the low 16 bits of the selector. */
uint32_t RSelectorCount(uint32_t selector, uint32_t mask, uint32_t explicitCount);
/* FUN_0024283b: pins a point into a rect, edges inclusive. */
void RPinInclusive(const int16_t rect[4], int16_t pt[2]);
/* FUN_00254128: out = a * b for 3x3 row-major double matrices. */
void RMatMul3(double out[9], const double a[9], const double b[9]);
/* FUN_0021201c: multiplies ints by a float in blocks of four, advancing `stride` ints after each
   one, until the pointer reaches `end`. */
void RScaleIntsStrided(int *first, const int *end, int stride, float factor);
/* Quicksort partition steps with a comparator: FUN_0002ab37, FUN_0008ed20, FUN_000a48ab
   (elements are compared by value against the pivot). Returns the split pointer. */
typedef int (*RLess32)(uint32_t a, uint32_t b);
uint32_t *RPartition32(uint32_t *first, uint32_t *last, uint32_t pivot, RLess32 less);
/* Binary searches with a comparator: FUN_001d3b66 (lower bound, less(elem, key)) and
   FUN_001d1e15 (upper bound, !less(key, elem)). */
uint32_t *RLowerBoundCmp(uint32_t *first, uint32_t *last, uint32_t key, RLess32 less);
uint32_t *RUpperBoundCmp(uint32_t *first, uint32_t *last, uint32_t key, RLess32 less);
#endif
