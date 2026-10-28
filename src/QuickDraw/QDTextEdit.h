// TextEdit over QDText: an editable, word-wrapped block of MacRoman text in a destination rectangle, as the original's text
// objects use the Carbon TextEdit manager (TENew, TEInsert, TEKey, TEClick, TESetSelect, TECalText, TEUpdate). One font and size
// for the whole record (the shell has no style runs yet). Return (13) breaks a line, Backspace (8) and forward delete (127)
// delete, the arrow keys are the Mac control characters 28 to 31.
#ifndef QDTEXTEDIT_H
#define QDTEXTEDIT_H
#include "QDText.h"

typedef enum { QDTEJustLeft = 0, QDTEJustCenter = 1, QDTEJustRight = -1 } QDTEJust;

typedef struct QDTERec {
    QDGrafPort *port;
    QDRect destRect;
    char *text;
    int length, capacity;
    int selStart, selEnd;          // the caret when equal
    int lineCount;
    int *lineStarts;               // lineCount + 1 entries, the last is the length
    int lineHeight;
    QDTEJust just;
    const char *font;              // PostScript name or NULL for the current
    double size;                   // 0 for the current
} QDTERec;

QDTERec *QDTENew(QDGrafPort *port, const QDRect *destRect);
void QDTEDispose(QDTERec *te);
void QDTESetText(QDTERec *te, const char *macRoman);
const char *QDTEGetText(const QDTERec *te, int *length);
void QDTESetStyle(QDTERec *te, const char *postScriptName, double points);
void QDTESetJust(QDTERec *te, QDTEJust just);
void QDTESetDestRect(QDTERec *te, const QDRect *destRect);
void QDTECalText(QDTERec *te);                         // re-wraps; called by every change
void QDTESetSelect(QDTERec *te, int start, int end);
void QDTEInsert(QDTERec *te, const char *macRoman, int length);   // replaces the selection
void QDTEDelete(QDTERec *te);                          // the selection
void QDTEKey(QDTERec *te, char c);
void QDTEClick(QDTERec *te, QDPoint where, int extend);   // a click sets the caret, extend moves the end of the selection
int QDTEGetOffset(const QDTERec *te, QDPoint where);   // the character offset nearest a point
QDPoint QDTEGetPoint(const QDTERec *te, int offset);   // the pen position (baseline left) of an offset
int QDTEGetHeight(const QDTERec *te);                  // all lines
void QDTEUpdate(QDTERec *te);                          // draws the lines (and the selection inverted) into the port
#endif
