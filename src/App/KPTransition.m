#import "KPTransition.h"
#include <math.h>
#include <string.h>

NSString *KPTransitionName(KPTransition kind)
{
    static NSString *names[] = {@"Fade", @"WipeRight", @"ClockFace", @"IrisHeart", @"IrisStar", @"Windmill", @"SquareSpiral", @"Waterfall", @"Vanish", @"MarchingAnts", @"Firecracker", @"PageTear", @"Engulf", @"Implode", @"Explode", @"Kaleidoscope",
        @"BarnDoor", @"IrisCircle", @"IrisBox", @"Jaws", @"LawnMower", @"OpenSesame", @"Push", @"SlideDown", @"SlideLeft", @"SlideRight", @"SlideUp", @"SpotLight",
        @"WipeAcross", @"WipeDown", @"WipeUp", @"Wiper", @"Zoom"};
    return (NSUInteger)kind < sizeof names / sizeof names[0] ? names[kind] : @"";
}

// the feathered edge: how much of the picture stays, 0 to 1, from the signed distance inside the shape in units of the feather width
static double KPFeather(double d) { return d <= -0.5 ? 0 : (d >= 0.5 ? 1 : d + 0.5); }

static unsigned KPHash(unsigned x, unsigned y)
{
    unsigned h = x * 374761393u + y * 668265263u;
    h = (h ^ (h >> 13)) * 1274126177u;
    return h ^ (h >> 16);
}

// The sixteen transitions of the engine's tool table are named but their code was not found; the shell's versions clear the
// picture in the pattern the name says: ClockFace sweeps like a clock hand from twelve o'clock, IrisHeart and IrisStar close a
// heart or a star in on the centre, Windmill sweeps four blades, SquareSpiral peels square rings from the outside in along a
// spiral, Waterfall lets every column slide down and out after its own delay, Vanish dissolves pixel by pixel. MarchingAnts eats
// in from the border behind a dashed line, Firecracker bursts from the centre in twelve rays, PageTear tears the page off from the
// top left along a ragged line, Engulf swallows it from the top left corner in a circle, Implode shrinks the picture into its centre,
// Explode throws it apart in blocks that fly outward, and Kaleidoscope (Kaleidoscope.qfx names SMPTE wipe 102, a diamond iris, tiled three times across and down with a soft edge) closes a feathered diamond in each of nine tiles.
// The Slide Show's list (GFXTransitions.MHK, STRL 7500, with its sound sections in the cfg) adds, again from the names: BarnDoor opens
// vertical doors from the centre, OpenSesame horizontal ones, IrisCircle and IrisBox close a circle and a rectangle in, Jaws bites from
// top and bottom with teeth, LawnMower clears twelve bands one after another as a snake (SMPTE 301), SpotLight closes a circle that drifts to the
// bottom right, Wiper sweeps across on the diagonal, WipeAcross, WipeDown, WipeUp and WipeRight clear from the right, top, bottom and
// left, Push and the four Slides move the picture out whole (Push toward the top left), and Zoom blows it up while it fades.

void KPTransitionApply(KPTransition kind, double t, const uint8_t *snapshot, uint8_t *out, long w, long h, size_t rowBytes)
{
    t = MIN(MAX(t, 0), 1);
    if (t <= 0) {
        memcpy(out, snapshot, rowBytes * (size_t)h);
        return;
    }
    if (kind == KPTransitionImplode) {
        // the picture is looked up again through a shrinking, and for the kaleidoscope folded, view of itself
        double s = 1 - t, cx = w / 2.0, cy = h / 2.0;
        if (s < 1e-9) memset(out, 0, rowBytes * (size_t)h);
        else for (long y = 0; y < h; y++)
            for (long x = 0; x < w; x++) {
                uint8_t *to = out + (size_t)y * rowBytes + (size_t)x * 4;
                double dx = (x + 0.5 - cx) / s, dy = (y + 0.5 - cy) / s;
                if (kind == KPTransitionKaleidoscope) {
                    double r = hypot(dx, dy), a = atan2(dx, -dy) + t * M_PI;
                    double wedge = M_PI / 3, f = fmod(fmod(a, 2 * wedge) + 2 * wedge, 2 * wedge);
                    if (f > wedge) f = 2 * wedge - f;                     // mirrored at every other wedge edge
                    dx = r * sin(f); dy = -r * cos(f);
                }
                long sx = (long)floor(cx + dx), sy = (long)floor(cy + dy);
                const uint8_t *from = sx >= 0 && sx < w && sy >= 0 && sy < h ? snapshot + (size_t)sy * rowBytes + (size_t)sx * 4 : NULL;
                for (int k = 0; k < 4; k++) to[k] = from ? from[k] : 0;
            }
        return;
    }
    if (kind == KPTransitionExplode) {
        // blocks of the picture fly outward from the centre, each at its own speed, and what leaves the picture is gone
        memset(out, 0, rowBytes * (size_t)h);
        double cx = w / 2.0, cy = h / 2.0, reach = 2.4 * 0.5 * hypot((double)w, (double)h);
        for (long y = 0; y < h; y++)
            for (long x = 0; x < w; x++) {
                unsigned bx = (unsigned)(x / 16), by = (unsigned)(y / 16);
                double dx = bx * 16 + 8 - cx, dy = by * 16 + 8 - cy, len = hypot(dx, dy);
                unsigned hv = KPHash(bx, by);
                if (len < 1) { double a = (hv % 6283) / 1000.0; dx = cos(a); dy = sin(a); len = 1; }
                double move = t * t * reach * (0.5 + 0.5 * ((hv >> 8) % 1000) / 1000.0);
                long nx = x + (long)lround(dx / len * move), ny = y + (long)lround(dy / len * move);
                if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                memcpy(out + (size_t)ny * rowBytes + (size_t)nx * 4, snapshot + (size_t)y * rowBytes + (size_t)x * 4, 4);
            }
        return;
    }
    if (kind >= KPTransitionPush && kind <= KPTransitionSlideUp) {
        // the picture moves out whole: Push toward the top left, the Slides by their name
        long ox = 0, oy = 0, sx = (long)floor(t * w), sy = (long)floor(t * h);
        switch (kind) {
        case KPTransitionPush: ox = -sx; oy = -sy; break;
        case KPTransitionSlideDown: oy = sy; break;
        case KPTransitionSlideLeft: ox = -sx; break;
        case KPTransitionSlideRight: ox = sx; break;
        default: oy = -sy; break;
        }
        memset(out, 0, rowBytes * (size_t)h);
        for (long y = 0; y < h; y++) {
            long fy = y - oy;
            if (fy < 0 || fy >= h) continue;
            for (long x = 0; x < w; x++) {
                long fx = x - ox;
                if (fx >= 0 && fx < w) memcpy(out + (size_t)y * rowBytes + (size_t)x * 4, snapshot + (size_t)fy * rowBytes + (size_t)fx * 4, 4);
            }
        }
        return;
    }
    if (kind == KPTransitionZoom) {
        // the picture is looked up through a growing view of itself and fades out
        double s = 1 + 4 * t, cx = w / 2.0, cy = h / 2.0, keep = 1 - t;
        for (long y = 0; y < h; y++)
            for (long x = 0; x < w; x++) {
                uint8_t *to = out + (size_t)y * rowBytes + (size_t)x * 4;
                long fx = (long)floor(cx + (x + 0.5 - cx) / s), fy = (long)floor(cy + (y + 0.5 - cy) / s);
                const uint8_t *from = fx >= 0 && fx < w && fy >= 0 && fy < h ? snapshot + (size_t)fy * rowBytes + (size_t)fx * 4 : NULL;
                for (int k = 0; k < 4; k++) to[k] = from ? (uint8_t)lround(from[k] * keep) : 0;
            }
        return;
    }
    long wipe = (long)floor(t * w);
    double cx = w / 2.0, cy = h / 2.0, diag = 0.5 * hypot((double)w, (double)h);
    double ringMax = MIN(w, h) / 2.0;
    for (long y = 0; y < h; y++)
        for (long x = 0; x < w; x++) {
            const uint8_t *from = snapshot + (size_t)y * rowBytes + (size_t)x * 4;
            uint8_t *to = out + (size_t)y * rowBytes + (size_t)x * 4;
            double dx = x + 0.5 - cx, dy = y + 0.5 - cy;
            double angle = atan2(dx, -dy);                      // 0 at twelve o'clock, clockwise
            if (angle < 0) angle += 2 * M_PI;
            double turn = angle / (2 * M_PI);
            BOOL cleared = NO;
            double soft = -1;     // >= 0: the share of the picture that stays at this pixel (a feathered edge)
            switch (kind) {
            case KPTransitionFade:
                for (int k = 0; k < 4; k++) to[k] = (uint8_t)lround(from[k] * (1 - t));
                continue;
            case KPTransitionWipeRight: cleared = x < wipe; break;
            case KPTransitionClockFace: cleared = turn < t; break;
            case KPTransitionWindmill: { double q = turn * 4; cleared = (q - floor(q)) < t; break; }
            case KPTransitionIrisStar: {
                double r = 0.75 + 0.25 * cos(5 * angle), s = 2.0 * (1 - t);
                cleared = hypot(dx, dy) / diag > s * r;
                break;
            }
            case KPTransitionIrisHeart: {
                double s = 4.0 * (1 - t) * 0.5 * diag / 1.6;
                double X = dx / s, Y = -dy / s * 1.0;
                double a = X * X + Y * Y - 1;
                cleared = s <= 0 || a * a * a - X * X * Y * Y * Y > 0;
                break;
            }
            case KPTransitionSquareSpiral: {
                double edge = MIN(MIN((double)x, (double)y), MIN((double)(w - 1 - x), (double)(h - 1 - y)));
                cleared = (edge + turn) / (ringMax + 1) < t;
                break;
            }
            case KPTransitionWaterfall: {
                double delay = (KPHash((unsigned)x, 7) % 1000) / 2000.0;          // 0...0.5
                long shift = (long)(fmin(fmax((t - delay) / 0.5, 0), 1) * h);
                const uint8_t *src = y >= shift ? snapshot + (size_t)(y - shift) * rowBytes + (size_t)x * 4 : NULL;
                for (int k = 0; k < 4; k++) to[k] = src ? src[k] : 0;
                continue;
            }
            case KPTransitionMarchingAnts: {
                double edge = MIN(MIN((double)x, (double)y), MIN((double)(w - 1 - x), (double)(h - 1 - y)));
                double front = t * (ringMax + 6);
                cleared = edge < front - 6 || (edge < front && (((x + y) / 4) & 1) == (long)(t * 40 + 0.5) % 2);   // a dashed line that walks
                break;
            }
            case KPTransitionFirecracker: {
                double f = 0.35 + 0.65 * fabs(cos(6 * angle));                // twelve rays
                cleared = hypot(dx, dy) / diag < t * 2.86 * f;
                break;
            }
            case KPTransitionPageTear: {
                double jag = 0.03 * sin(y * 0.15 + x * 0.05) * ((KPHash((unsigned)(y / 3), 11) % 100) / 100.0 * 0.5 + 0.5);
                cleared = (double)(x + y) / (double)(w + h) + jag < t * 1.07 - 0.035;
                break;
            }
            case KPTransitionEngulf: cleared = hypot((double)x, (double)y) < t * hypot((double)w, (double)h) * 1.001; break;
            case KPTransitionBarnDoor: cleared = fabs(dx) < t * w / 2.0; break;
            case KPTransitionOpenSesame: cleared = fabs(dy) < t * h / 2.0; break;
            case KPTransitionIrisCircle: soft = KPFeather(((1 - t) * diag - t * 0.06 * diag - hypot(dx, dy)) / (0.06 * diag)); break;
            case KPTransitionIrisBox: soft = KPFeather(((1 - t) * 1.04 - t * 0.06 - MAX(fabs(dx) / (w / 2.0), fabs(dy) / (h / 2.0))) / 0.06); break;
            case KPTransitionKaleidoscope: {
                // SMPTE wipe 102 (a diamond iris) repeated three times across and down, feathered (Kaleidoscope.qfx: smp2, hori 3, vert 3, soft 1)
                double tw = w / 3.0, th = h / 3.0, ux = fmod(x + 0.5, tw) - tw / 2, uy = fmod(y + 0.5, th) - th / 2;
                double norm = fabs(ux) / (tw / 2) + fabs(uy) / (th / 2);
                soft = KPFeather(((1 - t) * 2.05 - t * 0.1 - norm) / 0.1);
                break;
            }
            case KPTransitionJaws: {
                // each jaw's edge is a triangle wave of teeth, 32 wide and 12 high, that meets in the middle at the end
                double tooth = fabs(fmod((double)x, 32.0) - 16.0) / 16.0, edge = t * (h / 2.0 + 12) - tooth * 12;
                cleared = y < edge || y >= h - edge;
                break;
            }
            case KPTransitionLawnMower: {
                // SMPTE wipe 301, a snake: twelve bands cleared one after another, left to right and then right to left, the leading edge feathered
                double progress = t * 12, band = floor((double)y * 12 / h), edge = (progress - band) * w, feather = 0.03 * w;
                double reach = band >= 11 ? (progress >= 12 ? 1 : 0) : 0;
                if (band < floor(progress) || reach) soft = 0;
                else if (band > progress) soft = 1;
                else soft = KPFeather(((((long)band) % 2 == 0) ? (x + 0.5 - edge) : (w - x - 0.5 - edge)) / feather);
                break;
            }
            case KPTransitionSpotLight: {
                double sx = cx + t * cx * 0.5, sy = cy + t * cy * 0.5;
                cleared = hypot(x + 0.5 - sx, y + 0.5 - sy) > (1 - t) * diag;
                break;
            }
            case KPTransitionWiper: cleared = (x / (double)w + y / (double)h) / 2 < t; break;
            case KPTransitionWipeAcross: cleared = x >= w - wipe; break;
            case KPTransitionWipeDown: cleared = y < (long)floor(t * h); break;
            case KPTransitionWipeUp: cleared = y >= h - (long)floor(t * h); break;
            case KPTransitionVanish: cleared = (KPHash((unsigned)x, (unsigned)y) % 10000) / 10000.0 < t; break;
            default: break;
            }
            if (soft >= 0) { for (int k = 0; k < 4; k++) to[k] = (uint8_t)lround(from[k] * soft); }
            else for (int k = 0; k < 4; k++) to[k] = cleared ? 0 : from[k];
        }
}

