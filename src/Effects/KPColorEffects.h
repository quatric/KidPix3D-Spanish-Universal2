// Per-pixel colour effects of Kid Pix's effect brushes, ported from the
// engine's pixel functions. Colours are 8-bit RGB; hue is 0-359 degrees,
// saturation and value 0-255.
#ifndef KPColorEffects_h
#define KPColorEffects_h

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

void KPRGBToHSV(uint8_t r, uint8_t g, uint8_t b, int16_t *h, int16_t *s, int16_t *v);
void KPHSVToRGB(int16_t h, int16_t s, int16_t v, uint8_t *r, uint8_t *g, uint8_t *b);

typedef enum {
    KPEffectGreyscale,
    KPEffectSolarize,
    KPEffectPosterize,
    KPEffectHueShift,
    KPEffectNuclear,
    KPEffectXRay,
    KPEffectSepia,
    KPEffectLighten,
    KPEffectPointilize,
    KPEffectColorize,
} KPEffect;

// Applies an effect to one pixel. alternate is the brush's second mode: posterize
// uses 16 levels instead of 4, hue shift turns the other way (330 instead of 30 degrees),
// lighten darkens (adds 8 to each channel, or takes 8 away).
// The random numbers (in [0, 1)) of the pointilize effect come from this function, drand48 by default.
void KPSetRandom(double (*random01)(void));

// The colour the colorize effect paints with (the brush colour): pixels keep their value but take
// this colour's hue and saturation.
void KPSetBrushColor(uint8_t r, uint8_t g, uint8_t b);

void KPApplyEffect(KPEffect effect, int alternate, uint8_t *r, uint8_t *g, uint8_t *b);

typedef enum {
    KPNeighborEmboss,
    KPNeighborEdge,
} KPNeighborEffect;

// Effects that compare a pixel with the pixel two to the right and two below it
// (clamped to the picture; the caller supplies that neighbour). The result is a
// grey level written to r, g and b. Emboss gives the pixel's value plus 127 minus
// the neighbour's, clamped; edge folds that around the middle and doubles it, so
// flat areas come out light and changes dark.
void KPApplyNeighborEffect(KPNeighborEffect effect, uint8_t nr, uint8_t ng, uint8_t nb, uint8_t *r, uint8_t *g, uint8_t *b);

#ifdef __cplusplus
}
#endif

#endif
