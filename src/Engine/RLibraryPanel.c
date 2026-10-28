#include <stdlib.h>
#include <string.h>
#include "RLibraryPanel.h"

static int categoryOfCurrentTab(const RLibraryPanel *p) { return p->categoryOfTab[p->list->tab]; }

int RLibraryPanelRowCount(const RLibraryPanel *p)
{
    int n = 0;
    for (int i = 0; i < p->list->count; i++) n += p->list->items[i].category == categoryOfCurrentTab(p);
    return n;
}

int RLibraryPanelItemAtRow(const RLibraryPanel *p, int row)
{
    if (row < 0) return -1;
    for (int i = 0; i < p->list->count; i++)
        if (p->list->items[i].category == categoryOfCurrentTab(p) && row-- == 0) return i;
    return -1;
}

static int rowOfItem(const RLibraryPanel *p, int item)
{
    int row = 0;
    for (int i = 0; i < p->list->count; i++) {
        if (p->list->items[i].category != categoryOfCurrentTab(p)) continue;
        if (i == item) return row;
        row++;
    }
    return -1;
}

int RLibraryPanelFirstRow(const RLibraryPanel *p) { return (int)QDGetControlValue(p->scroll); }

static void scrollIntoView(RLibraryPanel *p)
{
    int row = rowOfItem(p, p->list->selection[p->list->tab]);
    if (row < 0) return;
    int first = RLibraryPanelFirstRow(p);
    if (row < first) QDSetControlValue(p->scroll, row);
    else if (row >= first + p->visibleRows) QDSetControlValue(p->scroll, row - p->visibleRows + 1);
}

void RLibraryPanelRefresh(RLibraryPanel *p)
{
    int rows = RLibraryPanelRowCount(p), max = rows > p->visibleRows ? rows - p->visibleRows : 0;
    QDSetControlRange(p->scroll, 0, max);
    QDSetControlValue(p->tabs[0], p->list->tab == 0);
    QDSetControlValue(p->tabs[1], p->list->tab == 1);
    // a tab whose remembered selection belongs to the other category (nothing chosen yet) starts at its first item
    if (rowOfItem(p, p->list->selection[p->list->tab]) < 0) {
        int first = RLibraryPanelItemAtRow(p, 0);
        if (first >= 0) p->list->selection[p->list->tab] = first;
    }
    scrollIntoView(p);
}

RLibraryPanel *RLibraryPanelNew(RLibraryList *list, const QDRect *content, const char *title, const int categoryOfTab[2],
                                void (*onChoose)(void *, int), void *user)
{
    RLibraryPanel *p = calloc(1, sizeof *p);
    p->list = list;
    p->categoryOfTab[0] = categoryOfTab[0];
    p->categoryOfTab[1] = categoryOfTab[1];
    p->onChoose = onChoose;
    p->user = user;
    p->lastRow = -1;
    p->window = QDNewWindow(content, title, true, false, p);
    int width = content->right - content->left, height = content->bottom - content->top;
    p->visibleRows = (height - RLibraryPanelTabHeight) / RLibraryPanelRowHeight;
    p->controls = QDNewControlList();
    QDRect r;
    QDSetRect(&r, 0, 0, (int16_t)(width / 2), RLibraryPanelTabHeight);
    p->tabs[0] = QDNewControl(p->controls, &r, "", true, 1, 0, 1, QDRadioButton, p);
    QDSetRect(&r, (int16_t)(width / 2), 0, (int16_t)width, RLibraryPanelTabHeight);
    p->tabs[1] = QDNewControl(p->controls, &r, "", true, 0, 0, 1, QDRadioButton, p);
    QDSetRect(&r, (int16_t)(width - RLibraryPanelScrollWidth), RLibraryPanelTabHeight, (int16_t)width, (int16_t)height);
    p->scroll = QDNewControl(p->controls, &r, "", true, 0, 0, 0, QDScrollBar, p);
    RLibraryPanelRefresh(p);
    return p;
}

void RLibraryPanelDispose(RLibraryPanel *p)
{
    if (!p) return;
    QDDisposeControlList(p->controls);
    QDDisposeWindow(p->window);
    free(p);
}

static void choose(RLibraryPanel *p, int item)
{
    if (item >= 0 && p->onChoose) p->onChoose(p->user, item);
}

static void press(RLibraryPanel *p, QDPoint local, uint32_t when)
{
    QDControl *c = NULL;
    int part = QDFindControl(p->controls, local, &c);
    if (c == p->tabs[0] || c == p->tabs[1]) {
        QDClickControl(p->controls, c, QDInCheckBox, 0);
        RLibraryListSelectTab(p->list, c == p->tabs[1]);
        RLibraryPanelRefresh(p);
        p->lastRow = -1;
        return;
    }
    if (c == p->scroll) {
        QDClickControl(p->controls, c, part, p->visibleRows);
        return;
    }
    int row = (local.v - RLibraryPanelTabHeight) / RLibraryPanelRowHeight;
    if (local.v < RLibraryPanelTabHeight || row >= p->visibleRows) return;
    int item = RLibraryPanelItemAtRow(p, RLibraryPanelFirstRow(p) + row);
    if (item < 0) return;
    RLibraryListSelect(p->list, item);
    if (p->lastRow == row && when - p->lastWhen <= 20) {
        choose(p, item);
        p->lastRow = -1;
    } else {
        p->lastRow = row;
        p->lastWhen = when;
    }
}

bool RLibraryPanelHandleEvent(RLibraryPanel *p, const QDEventRecord *e)
{
    if (e->what == QDMouseDown) {
        QDWindow *w = NULL;
        if (QDFindWindow(e->where, &w) != QDInContent || w != p->window) return false;
        QDRect content;
        QDGetWindowContent(p->window, &content);
        QDPoint local = {(int16_t)(e->where.v - content.top), (int16_t)(e->where.h - content.left)};
        press(p, local, e->when);
        return true;
    }
    if (e->what == QDKeyDown || e->what == QDAutoKey) {
        if (QDFrontWindow() != p->window) return false;
        int c = e->message & 0xff;
        if (c == 13 || c == 3) { choose(p, p->list->selection[p->list->tab]); return true; }
        if (c == 30 || c == 31) {
            int before = p->list->selection[p->list->tab];
            int after = RLibraryListStep(p->list, c == 31 ? 1 : -1);
            if (p->list->items[after].category != categoryOfCurrentTab(p)) p->list->selection[p->list->tab] = after = before;   // never into the other tab's items
            scrollIntoView(p);
            return true;
        }
    }
    return false;
}
