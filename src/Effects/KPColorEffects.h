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
} KPEffect;

// Applies an effect to one pixel. alternate is the brush's second mode: posterize
// uses 16 levels instead of 4, hue shift turns the other way (330 instead of 30 degrees).
void KPApplyEffect(KPEffect effect, int alternate, uint8_t *r, uint8_t *g, uint8_t *b);

#ifdef __cplusplus
}
#endif

#endif
