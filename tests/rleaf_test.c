#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/Engine/RLeaf.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
int main(void) {
    uint32_t v[4] = {10, 20, 30, 40};
    CHECK(RVecGet32(v, v + 4, 0) == 10 && RVecGet32(v, v + 4, 3) == 40 && RVecGet32(v, v + 4, 4) == 0 && RVecGet32(v, v + 4, -1) == 0);
    uint16_t w[3] = {1, 2, 3}; CHECK(RVecGet16(w, w + 3, 2) == 3 && RVecGet16(w, w + 3, 3) == 0);
    uint32_t src[6] = {1, 2, 3, 4, 5, 6}, dst[6] = {0};
    CHECK(RCopy12(src, src + 6, dst) == dst + 6 && dst[5] == 6);
    memset(dst, 0, sizeof dst); CHECK(RCopy8(src, src + 6, dst) == dst + 6 && dst[4] == 5);
    memset(dst, 0, sizeof dst); CHECK(RCopyBack8(src, src + 6, dst + 6) == dst && dst[0] == 1 && dst[5] == 6);
    memset(dst, 0, sizeof dst); CHECK(RCopyBack12(src, src + 6, dst + 6) == dst && dst[3] == 4);
    uint8_t b[6] = {1, 2, 3, 4, 5, 6}, bd[6] = {0};
    CHECK(RCopyBack3(b, b + 6, bd + 6) == bd && bd[0] == 1 && bd[5] == 6);
    CHECK(RFixedMul16(0x10000, 0x20000) == 0x20000 && RFixedMul16(0x8000, 0x8000) == 0x4000);
    uint8_t in[3] = {0, 0xff, 0x0f}, out[3]; RInvertRGB3(in, out); CHECK(out[0] == 0xff && out[1] == 0 && out[2] == 0xf0);
    int16_t pt[2] = {5, 5};
    CHECK(RPointInRecord(0, 0, 0, 10, 10, pt) && !RPointInRecord(-1, 0, 0, 10, 10, pt));
    int16_t edge[2] = {10, 5}; CHECK(!RPointInRecord(0, 0, 0, 10, 10, edge));
    uint16_t sw[4] = {0x1234, 1, 0xff00, 0}, so[4]; RSwap4x16(sw, so); CHECK(so[0] == 0x3412 && so[1] == 0x0100 && so[2] == 0x00ff);
    int ta[3] = {1, 2, 3}, tb[3] = {1, 2, 5};
    CHECK(RCompareTriple(ta, tb) == -2 && RCompareTriple(ta, ta) == 0 && RCompareTriple(ta, NULL) == 0);
    uint32_t k1 = 1, k2 = 3, k3 = 5, key = 3; const uint32_t *arr[3] = {&k1, &k2, &k3};
    CHECK(RUpperBound(arr, arr + 3, &key) == arr + 2);
    int16_t o, cl; RClampToLimit(10, 15, &o, &cl); CHECK(o == 10 && cl == 1); RClampToLimit(10, 4, &o, &cl); CHECK(o == 4 && cl == 0);
    CHECK(RUnitScale254(0) == 254.0f && RUnitScale254(2) == 508.0f);
    int16_t tens = 1, units = 2; RSplitTens(37, &tens, &units); CHECK(tens == 4 && units == 9);
    CHECK(RCompareUnsigned(1, 2) == -1 && RCompareUnsigned(2, 2) == 0 && RCompareUnsigned(3, 2) == 1);
    int16_t pairs[4] = {7, 8, 9, 10}, hi, lo; RPairAt(pairs, 2, 1, &hi, &lo); CHECK(hi == 9 && lo == 10);
    RPairAt(pairs, 2, 2, &hi, &lo); CHECK(hi == 0 && lo == 0);
    int h; CHECK(RHasHandleForMode(0x1975, &h, NULL) && !RHasHandleForMode(0x1976, &h, NULL) && !RHasHandleForMode(5, &h, &h));
    CHECK(RPickHandle(&h, NULL, 0) == &h && RPickHandle(NULL, &h, 0) == NULL && RPickHandle(NULL, &h, 1) == &h && RPickHandle(&h, &h, 1) == &h);
    int16_t top = 10, bot = 30; RRowShift(&top, &bot, 5, 2, 25); CHECK(top == 35 && bot == 55);
    uint32_t tbl[6] = {9, 100, 5, 200, 2, 300};
    CHECK(RLookupDescending(tbl, 3, 5, 0) == 200 && RLookupDescending(tbl, 3, 7, 1) == 1 && RLookupDescending(tbl, 3, 1, 2) == 2 && RLookupDescending(tbl, 3, 2, 0) == 300);
    printf("rleaf ok\n");
    return 0;
}
