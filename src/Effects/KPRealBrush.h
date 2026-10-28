// The stamp of the engine's real brush (RRealBrush slot FUN_001297a8): a pad of 8-bit coverages is laid down in up
// to three passes, a shadow, a glint and the paint. Per pixel with coverage c (255 counts as 254) the picture is
// mixed with a colour by the factor c / d: the shadow is black with d = 254 * shadowBias (pass 1, offset +shadowOffset
// right and down), the glint white with d = 254 * glintBias (pass 2, offset -glintOffset), the paint the brush colour
// with d = 254 * densityBias (254 for 0; the airbrush picks a random multiple per pixel instead). A pixel is only
// touched when a random number in 0...spatter is 0. A pass with offset 0 is skipped (shadowOffset and glintOffset
// of 0 mean no shadow and no glint). Settings come from the tool's section of KPD3.cfg.
#ifndef KPRealBrush_h
#define KPRealBrush_h

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    int brushID, spacing, spatter, densityBias, textureBias, smearBias, oscillation;
    int shadowOffset, shadowBias, glintOffset, glintBias;
    int dryOutRate, dryOutThreshold;
} KPRealBrushSettings;

// Reads the settings of the tool section from a KPD3.cfg (missing keys take the constructor's defaults of FUN_00129368: brushID 1001, spacing 1, densityBias 1, textureBias 1, everything else 0).
struct KPConfig;
void KPRealBrushSettingsFromConfig(const struct KPConfig *config, const char *section, KPRealBrushSettings *settings);

// Stamps the pad with its top-left corner at (left, top) of a premultiplied RGBA picture (width x height pixels, rows
// rowBytes apart, row 0 on top, byte order R, G, B, A as Core Graphics' premultiplied-last). The paint is opaque
// (r, g, b); random01 returns [0, 1).
// Dry-out: while painting (dryOutRate != 0) every dryOutRate-th touched pixel of the paint pass whose pad coverage is
// above dryOutThreshold loses 1 of its coverage, so the pad wears down; the pad is therefore changed in place (the
// engine reloads it at the start of each stroke) and *dryCounter counts the touched pixels (reset it with the pad).
void KPRealBrushStamp(uint8_t *pixels, int width, int height, size_t rowBytes,
                      uint8_t *pad, int padWidth, int padHeight, int left, int top,
                      const KPRealBrushSettings *settings, const uint8_t rgb[3], double (*random01)(void), unsigned *dryCounter);

#ifdef __cplusplus
}
#endif

#endif
