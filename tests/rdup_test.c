#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/Engine/RDup.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
static int freed; static RTreeNode *order[8];
static void fr(RTreeNode *n) { order[freed++] = n; }
int main(void) {
    CHECK(kRDupCount == 141);
    int cnt[9] = {0};
    for (unsigned i = 0; i < kRDupCount; i++) cnt[kRDupTable[i].kind]++;
    CHECK(cnt[RDUP_VEC4_PUSH] == 43 && cnt[RDUP_ADD16] == 23 && cnt[RDUP_TREE_ERASE] == 19 && cnt[RDUP_PEN_SIZE_1] == 16 && cnt[RDUP_NODE_ASSIGN] == 14);
    RTreeNode a = {0}, b = {0}, c = {0}, d = {0};
    a.right = &b; a.left = &c; b.left = &d;
    RTreeErase(&a, fr);
    CHECK(freed == 4 && order[0] == &b && order[1] == &d && order[2] == &a && order[3] == &c);
    RTreeErase(NULL, fr); CHECK(freed == 4);
    uint32_t o[3] = {1, 2, 3}; CHECK(RField4(o) == 2);
    uint8_t buf[32]; CHECK(RAdd16(buf) == buf + 16);
    uint32_t node[3] = {0, 0, 0}; CHECK(RNodeAssign(node, 9) == node && node[2] == 9 && RNodeAssign(NULL, 9) == NULL);
    RMapHeader m; memset(&m, 0xff, sizeof m); RMapInit(&m);
    CHECK(m.root == 0 && m.size0 == 0 && m.leftmost == &m.root && m.rightmost == &m.root && m.aux == 0);
    printf("rdup ok\n");
    return 0;
}
