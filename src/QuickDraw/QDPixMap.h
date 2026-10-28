// 32-bit pixel maps and CopyBits. A pixel is 0xAARRGGBB (QuickDraw's 32-bit direct pixels, alpha unused by
// the transfer modes). CopyBits stretches by nearest neighbour when the rects differ in size and honours an
// optional mask region (in destination coordinates).
#ifndef QDPIXMAP_H
#define QDPIXMAP_H
#include "QDRegion.h"

typedef struct {
    uint32_t *pixels;
    size_t rowWords;       // words per row (QuickDraw's rowBytes / 4)
    QDRect bounds;         // the coordinate system of the map
    bool owned;
} QDPixMap;

enum { QDSrcCopy = 0, QDSrcOr = 1, QDSrcXor = 2, QDSrcBic = 3, QDNotSrcCopy = 4, QDNotSrcOr = 5, QDNotSrcXor = 6, QDNotSrcBic = 7 };

bool QDNewPixMap(QDPixMap *pm, const QDRect *bounds);
void QDDisposePixMap(QDPixMap *pm);
uint32_t *QDPixelAddr(const QDPixMap *pm, int16_t h, int16_t v);   // NULL outside the bounds
void QDFillPixRect(QDPixMap *pm, const QDRect *r, uint32_t color);
void QDCopyBits(const QDPixMap *src, QDPixMap *dst, const QDRect *srcRect, const QDRect *dstRect, int mode, const QDRegion *mask);
#endif
