#include <stdio.h>
#include <stdlib.h>
#include "../src/Engine/RSpanSearch.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL %s:%d\n", __FILE__, __LINE__); exit(1); } } while (0)
int main(void) {
    RSpan r0[] = {{0, 5, 0}, {10, 20, 1}, {30, 40, 0}};
    RSpan r1[] = {{12, 14, 0}, {15, 50, 0}, {18, 19, 0}};
    RSpanRow rows[] = {{r0, 3}, {r1, 3}};
    int32_t rg[2] = {13, 16};
    int idx = -9; unsigned row = 99;
    CHECK(RSpanSearch(rows, 2, rg, 0, -1, &idx, &row, 0) == 1);
    CHECK(row == 1 && idx == 0);               /* smallest start among overlaps */
    CHECK(RSpanSearch(rows, 2, rg, 1, 1, &idx, &row, 1) == 1);
    CHECK(row == 0 && idx == 1);               /* only {10,20} overlaps */
    CHECK(RSpanSearch(rows, 2, rg, 1, -1, &idx, &row, 0) == 0 && row == 2);
    CHECK(RSpanSearch(rows, 2, rg, 0, 1, &idx, &row, 0) == 0);
    CHECK(RSpanSearch(rows, 2, rg, 0, 0, &idx, &row, 0) == 0);
    int32_t none[2] = {100, 200};
    CHECK(RSpanSearch(rows, 2, none, 0, -1, &idx, &row, 0) == 0);
    printf("rspansearch ok\n");
    return 0;
}
