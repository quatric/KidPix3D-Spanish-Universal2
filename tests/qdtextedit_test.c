#include <stdio.h>
#include <string.h>
#include "../src/QuickDraw/QDTextEdit.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
static int inkIn(QDPixMap *pm, int l, int t, int r, int b)
{
    int n = 0;
    for (int v = t; v < b; v++) for (int h = l; h < r; h++) n += *QDPixelAddr(pm, h, v) != 0xffffffff;
    return n;
}
int main(void)
{
    QDRect bounds; QDSetRect(&bounds, 0, 0, 200, 120);
    QDPixMap pm; QDGrafPort port;
    QDNewPixMap(&pm, &bounds); QDOpenPort(&port, &pm); QDEraseRect(&port, &bounds);
    QDTextSize(16);
    QDRect dest; QDSetRect(&dest, 10, 10, 110, 110);
    QDTERec *te = QDTENew(&port, &dest);
    CHECK(te->length == 0 && te->lineCount == 1 && te->lineHeight > 10);
    // typing
    for (const char *c = "Kid Pix"; *c; c++) QDTEKey(te, *c);
    int len; CHECK(strcmp(QDTEGetText(te, &len), "Kid Pix") == 0 && len == 7 && te->selStart == 7 && te->selEnd == 7);
    QDTEKey(te, 8); CHECK(strcmp(te->text, "Kid Pi") == 0);
    QDTEKey(te, 28); QDTEKey(te, 127);                        // left, then forward delete the "i"
    CHECK(strcmp(te->text, "Kid P") == 0 && te->selEnd == 5);
    QDTEKey(te, 13); CHECK(te->lineCount == 2 && te->text[5] == '\r');
    QDTEKey(te, 8); CHECK(te->lineCount == 1);
    // selection and replace
    QDTESetSelect(te, 0, 3); QDTEInsert(te, "Big", 3);
    CHECK(strcmp(te->text, "Big P") == 0 && te->selStart == 3);
    QDTESetSelect(te, 2, 0); CHECK(te->selStart == 0 && te->selEnd == 2);
    // word wrap: a long text breaks at spaces inside the 100 pixel width
    QDTESetText(te, "one two three four five six seven eight");
    CHECK(te->lineCount >= 3);
    for (int i = 0; i < te->lineCount; i++) {
        int s = te->lineStarts[i], e = te->lineStarts[i + 1];
        CHECK(e > s);
        char tmp[100]; memcpy(tmp, te->text + s, e - s); tmp[e - s] = 0;
        while (e - s > 0 && tmp[e - s - 1] == ' ') tmp[--e] = 0;
        CHECK(QDStringWidth(tmp) <= 100);
    }
    CHECK(te->lineStarts[te->lineCount] == te->length && QDTEGetHeight(te) == te->lineCount * te->lineHeight);
    // a word longer than the box breaks inside the word
    QDTESetText(te, "Supercalifragilisticexpialidocious"); CHECK(te->lineCount >= 2);
    // click and points
    QDTESetText(te, "hello world");
    QDPoint end = QDTEGetPoint(te, 11), start = QDTEGetPoint(te, 0);
    CHECK(start.h == 10 && end.h > start.h && end.v == start.v && start.v == 10 + QDFontAscent());
    QDPoint mid = QDTEGetPoint(te, 5);
    QDPoint click; click.h = mid.h + 1; click.v = (int16_t)(start.v - 2);
    CHECK(QDTEGetOffset(te, click) == 5);
    click.h = 0; CHECK(QDTEGetOffset(te, click) == 0);
    click.h = 190; CHECK(QDTEGetOffset(te, click) == 11);
    QDTEClick(te, click, 0); CHECK(te->selStart == 11 && te->selEnd == 11);
    click.h = start.h; QDTEClick(te, click, 1); CHECK(te->selStart == 0 && te->selEnd == 11);
    // second line is found by y
    QDTESetText(te, "ab\rcd");
    QDPoint second; second.h = 12; second.v = (int16_t)(10 + te->lineHeight + 3);
    CHECK(QDTEGetOffset(te, second) >= 3 && te->lineCount == 2);
    QDTEKey(te, 30); CHECK(te->selEnd <= 2);                    // up from the end of line 2
    // justification
    QDTESetText(te, "ab");
    int l0 = QDTEGetPoint(te, 0).h;
    QDTESetJust(te, QDTEJustRight); int r0 = QDTEGetPoint(te, 0).h;
    QDTESetJust(te, QDTEJustCenter); int c0 = QDTEGetPoint(te, 0).h;
    CHECK(r0 > c0 && c0 > l0);
    QDTESetJust(te, QDTEJustRight); CHECK(QDTEGetPoint(te, 2).h == 110);
    QDTESetJust(te, QDTEJustCenter); { int gl = QDTEGetPoint(te, 0).h - 10, gr = 110 - QDTEGetPoint(te, 2).h; CHECK(gl - gr <= 1 && gr - gl <= 1); }
    QDTESetJust(te, QDTEJustLeft);
    // style runs: a bigger range makes its line taller, widens the text and survives typing and deleting
    QDTESetText(te, "ab cd");
    int h0 = te->lineHeight, w0 = QDTEGetPoint(te, 5).h;
    QDTESetRunStyle(te, 3, 5, "Helvetica", 32);
    CHECK(te->runCount == 2 && te->runStarts[1] == 3 && te->runSizes[1] == 32);
    CHECK(te->lineHeight > h0 + 5 && QDTEGetPoint(te, 5).h > w0 + 10);
    CHECK(QDTERunAt(te, 2) == 0 && QDTERunAt(te, 3) == 1 && QDTERunAt(te, 5) == 1);
    QDTESetSelect(te, 5, 5); QDTEKey(te, 'e');                 // typed after the big text: big
    CHECK(te->runCount == 2 && te->runSizes[1] == 32 && te->length == 6);
    QDTESetSelect(te, 2, 2); QDTEKey(te, 'x');                  // typed in the small text: small, the big run moves right
    CHECK(te->runCount == 2 && te->runStarts[1] == 4 && te->runSizes[0] == 0);
    QDTESetSelect(te, 4, 7); QDTEDelete(te);                    // the whole big run goes
    CHECK(te->runCount == 1 && te->lineHeight == h0);
    QDTESetText(te, "ab cd");
    QDTESetRunStyle(te, 0, 2, "Helvetica", 32);                 // a big first run: at the start typing joins it
    QDTESetSelect(te, 0, 0); QDTEKey(te, 'q');
    CHECK(te->runCount == 2 && te->runStarts[1] == 3);
    // drawing: ink only inside the box, the selection inverts
    QDEraseRect(&port, &bounds);
    QDTESetText(te, "Kid Pix 3D");
    QDTEUpdate(te);
    CHECK(inkIn(&pm, 10, 10, 110, 40) > 50 && inkIn(&pm, 0, 0, 200, 8) == 0 && inkIn(&pm, 112, 0, 200, 120) == 0);
    QDEraseRect(&port, &bounds); QDTESetSelect(te, 0, 3); QDTEUpdate(te);
    CHECK(inkIn(&pm, 10, 10, 30, 10 + te->lineHeight) > 100);   // the inverted block is mostly ink
    // the tSTL container: count, then 48 byte records, exactly
    {
        uint8_t blob[2 + 3 * 48] = {0, 3};
        const uint8_t *rec = NULL;
        CHECK(QDTEParseStyleBlob(blob, sizeof blob, &rec) == 3 && rec == blob + 2);
        CHECK(QDTEParseStyleBlob(blob, sizeof blob - 1, NULL) == 0 && QDTEParseStyleBlob(blob, 2, NULL) == 0);
        blob[0] = 0; blob[1] = 0; CHECK(QDTEParseStyleBlob(blob, sizeof blob, NULL) == 0);
        blob[1] = 2; CHECK(QDTEParseStyleBlob(blob, sizeof blob, NULL) == 0);
    }
    QDTEDispose(te);
    QDDisposePixMap(&pm);
    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails != 0;
}
