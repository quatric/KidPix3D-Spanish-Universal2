#import "KPStampPaintView.h"

enum { N = 32 };      // a stamp's own size (the libraries' stamps are 32 x 32): the editor paints its pixels, each a cell of the grid

@implementation KPStampPaintView {
    uint8_t *_px;
    CGContextRef _cx;
    NSData *_undo, *_original;
    NSPoint _last;
}

- (instancetype)initWithFrame:(NSRect)frame stampImage:(CGImageRef)image
{
    if ((self = [super initWithFrame:frame])) {
        _px = calloc(N * N, 4);
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        _cx = CGBitmapContextCreate(_px, N, N, 8, N * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(space);
        CGContextSetRGBFillColor(_cx, 1, 1, 1, 1);
        CGContextFillRect(_cx, CGRectMake(0, 0, N, N));
        if (image) {      // a 32 x 32 stamp pixel for pixel; another size fitted in
            double w = CGImageGetWidth(image), h = CGImageGetHeight(image), s = MIN(N / w, N / h);
            CGContextSetInterpolationQuality(_cx, w == N && h == N ? kCGInterpolationNone : kCGInterpolationHigh);
            CGContextDrawImage(_cx, CGRectMake(floor((N - w * s) / 2), floor((N - h * s) / 2), round(w * s), round(h * s)), image);
        }
        CGContextTranslateCTM(_cx, 0, N);
        CGContextScaleCTM(_cx, 1, -1);                  // the painting calls take points from the top left
        _original = [[NSData alloc] initWithBytes:_px length:N * N * 4];
        _color = [[NSColor blackColor] retain];
    }
    return self;
}

- (void)dealloc
{
    CGContextRelease(_cx);
    free(_px);
    [_undo release]; [_original release]; [_color release]; [_changeHandler release];
    [super dealloc];
}

- (BOOL)isFlipped { return YES; }

- (void)changed { [self setNeedsDisplay:YES]; if (_changeHandler) _changeHandler(); }
- (void)saveUndo { [_undo release]; _undo = [[NSData alloc] initWithBytes:_px length:N * N * 4]; }

- (CGImageRef)copyImage { return CGBitmapContextCreateImage(_cx); }

- (void)drawRect:(NSRect)dirty
{
    CGContextRef g = [[NSGraphicsContext currentContext] CGContext];
    CGImageRef image = [self copyImage];
    CGContextSaveGState(g);
    CGContextSetInterpolationQuality(g, kCGInterpolationNone);
    CGContextTranslateCTM(g, 0, self.bounds.size.height);
    CGContextScaleCTM(g, 1, -1);
    CGContextDrawImage(g, self.bounds, image);
    CGContextRestoreGState(g);
    CGImageRelease(image);
    // the grid between the pixels
    CGFloat cw = self.bounds.size.width / N, ch = self.bounds.size.height / N;
    CGContextSetRGBStrokeColor(g, 0, 0, 0, 0.12);
    CGContextSetLineWidth(g, 1);
    for (int i = 1; i < N; i++) {
        CGContextMoveToPoint(g, round(i * cw) + 0.5, 0); CGContextAddLineToPoint(g, round(i * cw) + 0.5, self.bounds.size.height);
        CGContextMoveToPoint(g, 0, round(i * ch) + 0.5); CGContextAddLineToPoint(g, self.bounds.size.width, round(i * ch) + 0.5);
    }
    CGContextStrokePath(g);
}

// Whole pixels: the pencil one, the brush a 3 by 3 square, the eraser a 5 by 5 one, laid at every pixel of the line between the two.
- (void)dabAt:(int)x :(int)y colour:(uint32_t)c
{
    int r = _tool == KPStampPaintPencil ? 0 : _tool == KPStampPaintBrush ? 1 : 2;
    uint32_t *p = (uint32_t *)_px;
    for (int yy = y - r; yy <= y + r; yy++)
        for (int xx = x - r; xx <= x + r; xx++)
            if (xx >= 0 && yy >= 0 && xx < N && yy < N) p[yy * N + xx] = c;
}

- (void)paintFrom:(NSPoint)a to:(NSPoint)b
{
    BOOL eraser = _tool == KPStampPaintEraser;
    NSColor *c = [(eraser ? [NSColor whiteColor] : _color) colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
    uint8_t rgba[4] = {(uint8_t)lround(c.redComponent * 255), (uint8_t)lround(c.greenComponent * 255), (uint8_t)lround(c.blueComponent * 255), 255};
    uint32_t colour;
    memcpy(&colour, rgba, 4);
    int x0 = (int)floor(a.x), y0 = (int)floor(a.y), x1 = (int)floor(b.x), y1 = (int)floor(b.y);
    int dx = abs(x1 - x0), dy = -abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1, err = dx + dy;
    for (;;) {      // Bresenham: every pixel the line crosses
        [self dabAt:x0 :y0 colour:colour];
        if (x0 == x1 && y0 == y1) break;
        int e2 = 2 * err;
        if (e2 >= dy) { err += dy; x0 += sx; }
        if (e2 <= dx) { err += dx; y0 += sy; }
    }
    [self changed];
}

- (NSPoint)pixelAt:(NSEvent *)e
{
    NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
    return NSMakePoint(p.x * N / self.bounds.size.width, p.y * N / self.bounds.size.height);
}

- (void)mouseDown:(NSEvent *)e { [self saveUndo]; _last = [self pixelAt:e]; [self paintFrom:_last to:_last]; }
- (void)mouseDragged:(NSEvent *)e { NSPoint p = [self pixelAt:e]; [self paintFrom:_last to:p]; _last = p; }

- (void)transform:(BOOL)turn
{
    [self saveUndo];
    uint32_t *old = malloc(N * N * 4), *p = (uint32_t *)_px;
    memcpy(old, p, N * N * 4);
    for (int y = 0; y < N; y++)
        for (int x = 0; x < N; x++)
            p[y * N + x] = turn ? old[(N - 1 - x) * N + y] : old[y * N + (N - 1 - x)];
    free(old);
    [self changed];
}
- (void)rotate { [self transform:YES]; }
- (void)flip { [self transform:NO]; }

- (void)undo
{
    if (!_undo) return;
    NSData *now = [NSData dataWithBytes:_px length:N * N * 4];
    memcpy(_px, [_undo bytes], N * N * 4);
    [_undo release];
    _undo = [now retain];
    [self changed];
}

- (void)restoreOriginal { [self saveUndo]; memcpy(_px, [_original bytes], N * N * 4); [self changed]; }

@end
