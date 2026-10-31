#ifndef RRAMP_H
#define RRAMP_H
#include <stdint.h>

/* FUN_002732bc: scale and offset an RGBA colour: out = clamp(offset[i] + ((c[i] * scale[i]) >> 8), 0, 255).
   `xf` is eight shorts: four scales then four offsets. */
void RColorTransform(uint8_t c[4], const int16_t xf[8]);

/* FUN_0025cc28: builds a 256-entry RGB palette (768 bytes) from a colour stop list.
   Layout of `stops`: a count at +0, then entries of 5 bytes starting at +2: position (byte), r, g, b,
   one unused byte. With fewer than two stops every entry is the transformed first colour. Between two
   stops the colour moves linearly in 8.8 fixed point over (next position - position) entries; the last
   entry is the final stop's colour. Entries after the last position are left untouched. Every colour
   goes through RColorTransform first. */
void RBuildRamp(uint8_t out[768], const uint8_t *stops, const int16_t xf[8]);
#endif
