#include <stdlib.h>
#include <string.h>
#include "QDTextEdit.h"

static void applyStyle(const QDTERec *te)
{
    if (te->font) QDTextFont(te->font);
    if (te->size > 0) QDTextSize(te->size);
}

static int widthOf(const QDTERec *te, int from, int to)
{
    char tmp[1024];
    int n = to - from;
    if (n <= 0) return 0;
    if (n > 1023) n = 1023;
    memcpy(tmp, te->text + from, n);
    tmp[n] = 0;
    return QDStringWidth(tmp);
}

static int lineWidth(const QDTERec *te, int i)
{
    int s = te->lineStarts[i], e = te->lineStarts[i + 1];
    if (e > s && te->text[e - 1] == '\r') e--;
    return widthOf(te, s, e);
}

void QDTECalText(QDTERec *te)
{
    applyStyle(te);
    te->lineHeight = QDFontAscent() + QDFontDescent();
    free(te->lineStarts);
    int cap = 8, n = 0;
    int *starts = malloc(cap * sizeof(int));
    int wide = te->destRect.right - te->destRect.left;
    int start = 0;
    for (;;) {
        if (n + 2 > cap) { cap *= 2; starts = realloc(starts, cap * sizeof(int)); }
        starts[n++] = start;
        int i = start, lastSpace = -1, end = -1;
        while (i < te->length) {
            if (te->text[i] == '\r') { end = i + 1; break; }
            if (te->text[i] == ' ') lastSpace = i;
            if (widthOf(te, start, i + 1) > wide && i > start) {
                end = lastSpace >= start ? lastSpace + 1 : i;
                break;
            }
            i++;
        }
        if (end < 0) break;                  // the rest fits
        start = end;                         // a trailing return leaves an empty last line, opened by the next pass
    }
    // a text ending in a return has one more (empty) line; the sentinel is the length
    starts[n] = te->length;
    te->lineCount = n;
    te->lineStarts = starts;
}

QDTERec *QDTENew(QDGrafPort *port, const QDRect *destRect)
{
    QDTERec *te = calloc(1, sizeof *te);
    te->port = port;
    te->destRect = *destRect;
    te->capacity = 64;
    te->text = malloc(te->capacity);
    te->text[0] = 0;
    QDTECalText(te);
    return te;
}

void QDTEDispose(QDTERec *te)
{
    if (!te) return;
    free(te->text);
    free(te->lineStarts);
    free(te);
}

static void ensure(QDTERec *te, int need)
{
    if (need + 1 <= te->capacity) return;
    while (need + 1 > te->capacity) te->capacity *= 2;
    te->text = realloc(te->text, te->capacity);
}

void QDTESetText(QDTERec *te, const char *s)
{
    int n = (int)strlen(s);
    ensure(te, n);
    memcpy(te->text, s, n + 1);
    te->length = n;
    te->selStart = te->selEnd = n;
    QDTECalText(te);
}

const char *QDTEGetText(const QDTERec *te, int *length)
{
    if (length) *length = te->length;
    return te->text;
}

void QDTESetStyle(QDTERec *te, const char *font, double points) { te->font = font; te->size = points; QDTECalText(te); }
void QDTESetJust(QDTERec *te, QDTEJust just) { te->just = just; }
void QDTESetDestRect(QDTERec *te, const QDRect *r) { te->destRect = *r; QDTECalText(te); }

void QDTESetSelect(QDTERec *te, int start, int end)
{
    if (start < 0) start = 0;
    if (end > te->length) end = te->length;
    if (start > end) { int t = start; start = end; end = t; }
    te->selStart = start;
    te->selEnd = end;
}

void QDTEDelete(QDTERec *te)
{
    int s = te->selStart, e = te->selEnd;
    if (s == e) return;
    memmove(te->text + s, te->text + e, te->length - e + 1);
    te->length -= e - s;
    te->selStart = te->selEnd = s;
    QDTECalText(te);
}

void QDTEInsert(QDTERec *te, const char *s, int n)
{
    QDTEDelete(te);
    ensure(te, te->length + n);
    memmove(te->text + te->selStart + n, te->text + te->selStart, te->length - te->selStart + 1);
    memcpy(te->text + te->selStart, s, n);
    te->length += n;
    te->selStart = te->selEnd = te->selStart + n;
    QDTECalText(te);
}

static int lineOf(const QDTERec *te, int offset)
{
    int line = 0;
    while (line + 1 < te->lineCount && offset >= te->lineStarts[line + 1]) line++;
    return line;
}

void QDTEKey(QDTERec *te, char c)
{
    int p = te->selEnd;
    switch (c) {
    case 8:
        if (te->selStart == te->selEnd && te->selStart > 0) te->selStart--;
        QDTEDelete(te);
        break;
    case 127:
        if (te->selStart == te->selEnd && te->selEnd < te->length) te->selEnd++;
        QDTEDelete(te);
        break;
    case 28: QDTESetSelect(te, te->selStart == te->selEnd ? p - 1 : te->selStart, te->selStart == te->selEnd ? p - 1 : te->selStart); break;
    case 29: QDTESetSelect(te, te->selStart == te->selEnd ? p + 1 : te->selEnd, te->selStart == te->selEnd ? p + 1 : te->selEnd); break;
    case 30: case 31: {
        int line = lineOf(te, p), target = line + (c == 31 ? 1 : -1);
        if (target < 0) { QDTESetSelect(te, 0, 0); break; }
        if (target >= te->lineCount) { QDTESetSelect(te, te->length, te->length); break; }
        QDPoint at = QDTEGetPoint(te, p);
        QDPoint pt; pt.h = at.h; pt.v = (int16_t)(te->destRect.top + target * te->lineHeight + 1);
        int o = QDTEGetOffset(te, pt);
        QDTESetSelect(te, o, o);
        break;
    }
    default: {
        char ch = c == 3 ? '\r' : c;
        if ((unsigned char)ch >= 32 || ch == '\r') QDTEInsert(te, &ch, 1);
    }
    }
}

static int lineLeft(const QDTERec *te, int line)
{
    int free = (te->destRect.right - te->destRect.left) - lineWidth(te, line);
    if (te->just == QDTEJustCenter) return te->destRect.left + free / 2;
    if (te->just == QDTEJustRight) return te->destRect.left + free;
    return te->destRect.left;
}

QDPoint QDTEGetPoint(const QDTERec *te, int offset)
{
    applyStyle(te);
    if (offset > te->length) offset = te->length;
    int line = lineOf(te, offset);
    QDPoint p;
    int s = te->lineStarts[line];
    p.h = (int16_t)(lineLeft(te, line) + widthOf(te, s, offset));
    p.v = (int16_t)(te->destRect.top + line * te->lineHeight + QDFontAscent());
    return p;
}

int QDTEGetOffset(const QDTERec *te, QDPoint where)
{
    applyStyle(te);
    int line = (where.v - te->destRect.top) / (te->lineHeight ? te->lineHeight : 1);
    if (where.v < te->destRect.top) line = 0;
    if (line >= te->lineCount) line = te->lineCount - 1;
    int s = te->lineStarts[line], e = te->lineStarts[line + 1];
    if (e > s && te->text[e - 1] == '\r') e--;
    int x = where.h - lineLeft(te, line);
    int best = s;
    for (int i = s; i <= e; i++) {
        int w = widthOf(te, s, i), wn = i < e ? widthOf(te, s, i + 1) : w;
        if (x < (w + wn) / 2 || i == e) { best = i; break; }
        best = i + 1;
    }
    return best;
}

void QDTEClick(QDTERec *te, QDPoint where, int extend)
{
    int o = QDTEGetOffset(te, where);
    if (extend) QDTESetSelect(te, te->selStart == te->selEnd ? te->selStart : te->selStart, o);
    else QDTESetSelect(te, o, o);
}

int QDTEGetHeight(const QDTERec *te) { return te->lineCount * te->lineHeight; }

void QDTEUpdate(QDTERec *te)
{
    applyStyle(te);
    for (int line = 0; line < te->lineCount; line++) {
        int s = te->lineStarts[line], e = te->lineStarts[line + 1];
        if (e > s && te->text[e - 1] == '\r') e--;
        char tmp[1024];
        int n = e - s > 1023 ? 1023 : e - s;
        memcpy(tmp, te->text + s, n);
        tmp[n] = 0;
        QDPoint p = QDTEGetPoint(te, s);
        QDMoveTo(te->port, p.h, p.v);
        QDDrawString(te->port, tmp);
        // the selection on this line, inverted
        int a = te->selStart > s ? te->selStart : s, b = te->selEnd < e ? te->selEnd : e;
        if (te->selStart != te->selEnd && a < b) {
            QDRect r;
            QDPoint pa = QDTEGetPoint(te, a), pb = QDTEGetPoint(te, b);
            QDSetRect(&r, pa.h, te->destRect.top + line * te->lineHeight, pb.h, te->destRect.top + (line + 1) * te->lineHeight);
            QDInvertRect(te->port, &r);
        }
    }
}
