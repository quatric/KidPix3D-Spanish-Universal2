// A small SWF renderer for the tSWF resources (Stickers and 2D Toons): SWF versions 3 to 10 as
// the libraries use them: DefineShape/2/3, DefineBitsLossless/2, PlaceObject2, RemoveObject2,
// SetBackgroundColor and ShowFrame; solid, gradient and bitmap fills, and lines.
#ifndef MHKSWF_H
#define MHKSWF_H
#include <CoreGraphics/CoreGraphics.h>
#include <stddef.h>
#include <stdint.h>

typedef struct MHKSWF MHKSWF;

// Copies the data. NULL when it is not an uncompressed SWF.
MHKSWF *MHKSWFCreate(const uint8_t *data, size_t length);
void MHKSWFFree(MHKSWF *swf);
size_t MHKSWFFrameCount(const MHKSWF *swf);
double MHKSWFFrameRate(const MHKSWF *swf);
// The stage size in points (twips / 20).
void MHKSWFSize(const MHKSWF *swf, double *width, double *height);
void MHKSWFBackground(const MHKSWF *swf, double *red, double *green, double *blue);
// Draws a frame into the rectangle (0, 0, width * scale, height * scale) of the context, with the
// stage's top at the rectangle's top. The background is not painted.
void MHKSWFDrawFrame(const MHKSWF *swf, size_t frame, CGContextRef context, double scale);
#endif
