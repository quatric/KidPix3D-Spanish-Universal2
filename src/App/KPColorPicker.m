#import "KPColorPicker.h"
#include "../MHK/MHK.h"
#include "../MHK/MHKImage.h"
#include "../MHK/MHKPlayer.h"

static const int kScale = 2;
static const int kCell = 11;

@implementation KPColorPicker {
    uint8_t *_pixels;            // premultiplied RGBA, 152 x 146, top row first
    size_t _w, _h;
    CGImageRef _picture;
    BOOL _splat;
    CGFloat _scale;
}

static NSColor *WheelColor(double x, double y, double cx, double cy, double radius)
{
    double dx = x - cx, dy = y - cy;
    double r = MIN(1.0, sqrt(dx * dx + dy * dy) / radius);
    double hue = atan2(dy, dx) / (2 * M_PI);
    if (hue < 0) hue += 1;
    return [NSColor colorWithDeviceHue:hue saturation:MIN(1.0, r * 1.6) brightness:1.0 - 0.45 * MAX(0.0, r - 0.55) / 0.45 alpha:1];
}

+ (instancetype)pickerWithResourcesPath:(NSString *)resources
{
    MHKArchive *a = MHKArchiveOpen([[resources stringByAppendingPathComponent:@"Data/BigPicker.MHK"] fileSystemRepresentation]);
    if (!a) return nil;
    size_t length = 0;
    const uint8_t *data = MHKArchiveResourceData(a, MHK_TYPE('t', 'B', 'M', 'P'), 1500, &length);
    size_t palLength = 0;
    const uint8_t *pal = MHKArchiveResourceData(a, MHK_TYPE('t', 'P', 'A', 'L'), 1500, &palLength);
    CGImageRef mask = data ? MHKImageCreate(data, length, pal) : NULL;
    MHKArchiveClose(a);
    if (!mask) return nil;
    KPColorPicker *v = [[[self alloc] initWithFrame:NSMakeRect(0, 0, CGImageGetWidth(mask) * kScale, CGImageGetHeight(mask) * kScale)] autorelease];
    v->_w = CGImageGetWidth(mask);
    v->_h = CGImageGetHeight(mask);
    v->_pixels = calloc(v->_w * v->_h, 4);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(v->_pixels, v->_w, v->_h, 8, v->_w * 4, space, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(ctx, CGRectMake(0, 0, v->_w, v->_h), mask);
    CGContextRelease(ctx);
    CGColorSpaceRelease(space);
    CGImageRelease(mask);
    // Fill each lit mask pixel with the colour of its swatch cell.
    double cx = v->_w / 2.0, cy = v->_h / 2.0, radius = MIN(cx, cy);
    for (size_t y = 0; y < v->_h; y++) for (size_t x = 0; x < v->_w; x++) {
        uint8_t *p = v->_pixels + (y * v->_w + x) * 4;
        if (p[3] < 128 || (p[0] + p[1] + p[2]) / 3 < 128) { p[0] = p[1] = p[2] = p[3] = 0; continue; }
        NSColor *c = WheelColor((x / kCell) * kCell + kCell / 2, (y / kCell) * kCell + kCell / 2, cx, cy, radius);
        p[0] = (uint8_t)lround(c.redComponent * 255); p[1] = (uint8_t)lround(c.greenComponent * 255); p[2] = (uint8_t)lround(c.blueComponent * 255); p[3] = 255;
    }
    CGColorSpaceRef s2 = CGColorSpaceCreateDeviceRGB();
    CGDataProviderRef prov = CGDataProviderCreateWithData(NULL, v->_pixels, v->_w * v->_h * 4, NULL);
    v->_picture = CGImageCreate(v->_w, v->_h, 8, 32, v->_w * 4, s2, kCGImageAlphaPremultipliedLast, prov, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(prov);
    CGColorSpaceRelease(s2);
    return v;
}

+ (instancetype)splatPickerWithResourcesPath:(NSString *)resources scale:(CGFloat)scale
{
    MHKArchive *a = MHKArchiveOpen([[resources stringByAppendingPathComponent:@"Data/BigPicker.MHK"] fileSystemRepresentation]);
    if (!a) return nil;
    MHKPlayer *player = MHKPlayerCreate(a, 1502);
    if (!player) { MHKArchiveClose(a); return nil; }
    CGSize s = MHKPlayerSize(player);
    KPColorPicker *v = [[[self alloc] initWithFrame:NSMakeRect(0, 0, s.width * scale, s.height * scale)] autorelease];
    v->_splat = YES;
    v->_scale = scale;
    v->_w = (size_t)s.width;
    v->_h = (size_t)s.height;
    v->_pixels = calloc(v->_w * v->_h, 4);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(v->_pixels, v->_w, v->_h, 8, v->_w * 4, space, kCGImageAlphaPremultipliedLast);
    MHKPlayerDrawFrame(player, 0, ctx);
    CGContextRelease(ctx);
    CGDataProviderRef prov = CGDataProviderCreateWithData(NULL, v->_pixels, v->_w * v->_h * 4, NULL);
    v->_picture = CGImageCreate(v->_w, v->_h, 8, 32, v->_w * 4, space, kCGImageAlphaPremultipliedLast, prov, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(prov);
    CGColorSpaceRelease(space);
    MHKPlayerFree(player);
    MHKArchiveClose(a);
    return v;
}

- (void)dealloc { CGImageRelease(_picture); free(_pixels); [_pickHandler release]; [_dropperHandler release]; [super dealloc]; }

// The picture's own pixel position (top row first) of a point of the view, or NO outside it.
- (BOOL)picturePixelAtPoint:(NSPoint)point x:(long *)ox y:(long *)oy
{
    long x = (long)(point.x / _scale), y = (long)(_h - 1 - point.y / _scale);
    if (point.x < 0 || point.y < 0 || x >= (long)_w || y < 0 || y >= (long)_h) return NO;
    *ox = x; *oy = y;
    return YES;
}

- (NSColor *)colorAtPoint:(NSPoint)point
{
    if (_splat) {
        long px, py;
        if (![self picturePixelAtPoint:point x:&px y:&py]) return nil;
        double dx = (px - 226) / 80.0, dy = (py - 168) / 72.0;     // the swatch cluster, an ellipse in the picture
        if (dx * dx + dy * dy > 1) return nil;
        const uint8_t *q = _pixels + ((size_t)py * _w + (size_t)px) * 4;
        if (q[3] < 250) return nil;
        return [NSColor colorWithDeviceRed:q[0] / 255.0 green:q[1] / 255.0 blue:q[2] / 255.0 alpha:1];
    }
    long x = (long)(point.x / kScale), y = (long)(_h - 1 - point.y / kScale);
    if (point.x < 0 || point.y < 0 || x >= (long)_w || y < 0 || y >= (long)_h) return nil;
    const uint8_t *p = _pixels + (y * _w + x) * 4;
    if (p[3] == 0) return nil;
    return [NSColor colorWithDeviceRed:p[0] / 255.0 green:p[1] / 255.0 blue:p[2] / 255.0 alpha:1];
}

- (void)drawRect:(NSRect)dirty
{
    if (_splat) {
        CGContextRef c = [[NSGraphicsContext currentContext] CGContext];
        CGContextSetInterpolationQuality(c, kCGInterpolationHigh);
        CGContextDrawImage(c, NSRectToCGRect(self.bounds), _picture);
        return;
    }
    [[NSColor blackColor] setFill];
    NSRectFill(self.bounds);
    CGContextRef ctx = [[NSGraphicsContext currentContext] CGContext];
    CGContextSetInterpolationQuality(ctx, kCGInterpolationNone);
    CGContextDrawImage(ctx, NSRectToCGRect(self.bounds), _picture);
}

- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }

- (void)mouseDown:(NSEvent *)event
{
    if (_splat) {
        long px, py;
        if ([self picturePixelAtPoint:[self convertPoint:[event locationInWindow] fromView:nil] x:&px y:&py] && px >= 150 && px < 182 && py >= 54 && py < 80) {
            if (self.dropperHandler) self.dropperHandler();     // the eye dropper at the splat's top left
            return;
        }
    }
    NSColor *c = [self colorAtPoint:[self convertPoint:[event locationInWindow] fromView:nil]];
    if (c && self.pickHandler) self.pickHandler(c);
}
@end
