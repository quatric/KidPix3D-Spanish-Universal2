// The blur and smear brushes (Rembrandt::RBlurBrush and RSmearBrush, slot 19 of each) as subclasses of RToolBase, like RRealBrushTool: slot 9
// walks the stroke, slot 19 (the segment hook) does the brush's work through the ported steps (`KPBlurBrushStamp`, `KPSmearBrushStep`).
// Blur stamps its pad at every position the walk reaches (also at the press); smear carries a square of paint along, picking it up and
// laying it down on each segment, and starts from the square at the press.
#ifndef RPADBRUSHTOOL_H
#define RPADBRUSHTOOL_H
#include "RToolBase.h"
#include "RToolMgr.h"

typedef enum { RPadBrushBlur, RPadBrushSmear } RPadBrushKind;

typedef struct {
    RToolBase base;                  // first
    RPadBrushKind kind;
    uint8_t *pixels;                 // 4 bytes per pixel, row 0 on top
    int width, height;
    size_t rowBytes;
    const uint8_t *pad;              // the pad, not owned
    int padWidth, padHeight;
    int x, y;                        // blur: the pad's centre as the walk reached it
    uint8_t *carry;                  // smear: the carried square (pen x pen x 4), owned
    int pen, left, top;              // smear: the square's size and its top left corner
    RTool rtool;
} RPadBrushTool;

void RPadBrushToolInit(RPadBrushTool *tool, RPadBrushKind kind, uint8_t *pixels, int width, int height, size_t rowBytes,
                       const uint8_t *pad, int padWidth, int padHeight);
void RPadBrushToolFree(RPadBrushTool *tool);
#endif
