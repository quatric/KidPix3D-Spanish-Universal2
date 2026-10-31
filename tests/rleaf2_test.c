#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/Engine/RLeaf2.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
static int lt(uint32_t a, uint32_t b) { return a < b; }
int main(void) {
    uint8_t be[6] = {0x12, 0x34, 0xde, 0xad, 0xbe, 0xef}; uint16_t o2[2]; uint32_t cons = 0;
    CHECK(RReadBE16x2Checked(be, 4, o2, &cons) && o2[0] == 0x1234 && cons == 4);
    uint8_t small[4] = {0x01, 0x00, 0, 0}; CHECK(!RReadBE16x2Checked(small, 4, o2, &cons));
    uint16_t tag = 0, s; uint32_t av = 6, l; int tot = 0;
    CHECK(RReadBE16Then32Tagged(&tag, be, &av, &s, &l, &tot) && tag == 0xb && l == 0xdeadbeef && tot == 6);
    CHECK(RWalkNext(100, 4, 5, 2) == 104 && RWalkNext(100, -4, 5, 2) == 100 + 4 * -4 + 4);
    CHECK(RPointDistance(0, 0, 3, 4) == 5.0 && RPointDistance(1, 1, 1, 1) == 0.0001);
    float in[4] = {1, 2, 3, 4}, out[4]; RMapRectF(2, 3, 10, 20, in, out);
    CHECK(out[0] == 12 && out[1] == 26 && out[2] == 6 && out[3] == 12);
    int16_t pt[2] = {5, 7}; CHECK(RMapPointRound(1.5f, 0.5f, 0, 0, pt) == ((4u << 16) | 8));
    uint32_t a[8] = {1, 2, 3, 4, 5, 6, 7, 8}, d[8] = {0};
    CHECK(RCopyWords(a, a + 8, d, 4) == d + 8 && d[7] == 8);
    memset(d, 0, sizeof d); CHECK(RCopyWordsBack(a, a + 6, d + 6, 3) == d && d[5] == 6 && d[0] == 1);
    uint8_t hdr[20]; for (int i = 0; i < 20; i++) hdr[i] = (uint8_t)i; uint8_t ho[20];
    CHECK(RSwapHeader20(hdr, ho, 20) == 0x14 && ho[0] == 3 && ho[3] == 0 && ho[16] == 17 && ho[17] == 16 && ho[19] == 18 && !RSwapHeader20(hdr, ho, 19));
    uint32_t pi[6] = {1, 2, 3, 4, 5, 6}, po[6]; RCopyPairs3(pi, po, -1); CHECK(po[0] == 5 && po[1] == 6 && po[2] == 3 && po[4] == 1);
    RCopyPairs3(pi, po, 0); CHECK(po[0] == 1 && po[5] == 6);
    uint8_t rgba[4] = {255, 0, 51, 255}; float fo[4]; CHECK(RColorBytesToFloat(rgba, fo, 1) == 3 && fo[0] == 1.0f && fo[2] > 0.19f && fo[2] < 0.21f);
    uint32_t sh[2]; RSwapHalves2(0x00010002, 0xaaaabbbb, sh); CHECK(sh[0] == 0x00020001 && sh[1] == 0xbbbbaaaa);
    int16_t w, h; RSizeOrDefault(0, 0, 9, 4, &w, &h); CHECK(w == 10 && h == 5);
    RSizeOrDefault(5, 0, 4, 4, &w, &h); CHECK(w == 0x1a && h == 0x1a);
    CHECK(RSelectorCount(0, 0xff, 9) == 9 && RSelectorCount(0x10000, 0xf0f0, 9) == 8 && RSelectorCount(0x30005, 0, 9) == 5);
    int16_t rect[4] = {0, 0, 10, 10}, p2[2] = {-5, 20}; RPinInclusive(rect, p2); CHECK(p2[0] == 0 && p2[1] == 10);
    double id[9] = {1, 0, 0, 0, 1, 0, 0, 0, 1}, m[9] = {1, 2, 3, 4, 5, 6, 7, 8, 9}, r[9];
    RMatMul3(r, m, id); CHECK(memcmp(r, m, sizeof m) == 0);
    double sc[9] = {2, 0, 0, 0, 2, 0, 0, 0, 2}; RMatMul3(r, m, sc); CHECK(r[4] == 10 && r[8] == 18);
    int iv[8] = {1, 2, 3, 4, 5, 6, 7, 8}; RScaleIntsStrided(iv, iv + 8, 1, 2.0f); CHECK(iv[0] == 2 && iv[7] == 16);
    uint32_t arr[6] = {5, 1, 9, 3, 7, 2};
    uint32_t *sp = RPartition32(arr, arr + 6, 5, lt);
    CHECK(sp >= arr && sp < arr + 6);
    for (uint32_t *q = arr; q < sp; q++) CHECK(*q <= 5);
    uint32_t sorted[5] = {1, 3, 3, 5, 8};
    CHECK(RLowerBoundCmp(sorted, sorted + 5, 3, lt) == sorted + 1 && RUpperBoundCmp(sorted, sorted + 5, 3, lt) == sorted + 3);
    printf("rleaf2 ok\n");
    return 0;
}
