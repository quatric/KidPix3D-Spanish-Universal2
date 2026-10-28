#include "KPWarpEffects.h"
#include <math.h>

#define KP_PI 3.1415927f

void KPWarpPoint(KPWarp warp, int strength, int alternate, float radius, float *x, float *y)
{
    float px = *x, py = *y;
    if (px == 0 && py == 0)
        return;
    float r = sqrtf(px * px + py * py);
    float angle = atan2f(py, px);
    switch (warp) {
    case KPWarpPinch: {
        // The distance becomes the geometric mean of itself and the radius (towards the edge).
        float pinched = sqrtf(r * radius);
        if (pinched < radius) {
            *x = cosf(angle) * pinched;
            *y = pinched * sinf(angle);
        }
        break;
    }
    case KPWarpSpherize:
        // Inside the radius the distance becomes r * r / radius (towards the centre).
        if (r < radius) {
            float pulled = (r * r) / radius;
            *x = cosf(angle) * pulled;
            *y = pulled * sinf(angle);
        }
        break;
    case KPWarpRipple:
        if (!strength)
            break;
        if (!alternate) {
            float period = (8.0f / (float)strength) * KP_PI;
            float nx = cosf(py / period) * KP_PI + px;
            *x = nx;
            *y = py + sinf(nx / period) * KP_PI;
        } else {
            float period = (float)strength * 5.0f;
            float v = py / period;
            float nx = sinf(v) * period + cosf(v) * period + sinf(px / period) * period + cosf(px / period) * period + px;
            *x = nx;
            float w = nx / period;
            *y = py + (cosf(w) * period + sinf(v) * period + cosf(v) * period + sinf(w) * period);
        }
        break;
    case KPWarpWhirl: {
        if (!strength)
            break;
        // The twist grows towards the centre: sqrt(r * radius) / r * pi / (6 / strength).
        float twist = ((sqrtf(r * radius) / r) * KP_PI) / (6.0f / (float)strength);
        float turned = alternate ? angle - twist : angle + twist;
        *x = cosf(turned) * r;
        *y = r * sinf(turned);
        break;
    }
    }
}

void KPWarpImage(const uint32_t *src, uint32_t *dst, int width, int height, size_t rowWords,
                 KPWarp warp, int strength, int alternate, int cx, int cy, uint32_t outside)
{
    int side = width > height ? width : height;
    float radius = (float)(side >> 1);
    for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
            float fx = (float)(x - cx), fy = (float)(y - cy);
            KPWarpPoint(warp, strength, alternate, radius, &fx, &fy);
            int sx = (int)fx + cx, sy = (int)fy + cy;
            if (sx < width && sx >= 1 && sy < height && sy >= 1)
                dst[(size_t)y * rowWords + x] = src[(size_t)sy * rowWords + sx];
            else
                dst[(size_t)y * rowWords + x] = outside;
        }
    }
}

void KPShearImage(const uint32_t *src, uint32_t *dst, int width, int height, size_t rowWords,
                  int strength, int alternate, double (*random01)(void))
{
    int reach = strength * (alternate ? 12 : 3);
    for (int y = 0; y < height; y++) {
        int shift = (int)((float)(2 * reach) * (float)random01() + 0.5f) - reach;
        for (int x = 0; x < width; x++) {
            int target = x + shift;
            if (target >= 0 && target < width)
                dst[(size_t)y * rowWords + target] = src[(size_t)y * rowWords + x];
        }
    }
}
