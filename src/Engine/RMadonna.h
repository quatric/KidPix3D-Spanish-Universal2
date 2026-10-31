#ifndef RMADONNA_H
#define RMADONNA_H
#include <stdint.h>
#include <stddef.h>

/* RMadonna (vtable 0x353e28): a stamp-style object with four sub-objects of 0xfc0 bytes each,
   starting at +0x11c (FUN_00132a26 / FUN_00132ad6 walk them). */
enum { RMadonnaSubCount = 4, RMadonnaSubBase = 0x11c, RMadonnaSubStride = 0xfc0 };
size_t RMadonnaSubOffset(int index);

/* Slot 0x44 (FUN_00133110) returns this constant. */
int RMadonnaConstant(void);

/* Slot 0x0 (FUN_00132ab2) after the base setup doubles the three extent shorts at +0x3c/+0x3e/+0x40. */
void RMadonnaDoubleExtents(int16_t extents[3]);
#endif
