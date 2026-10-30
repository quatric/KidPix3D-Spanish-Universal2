#import "KPStampPaintView.h"

enum { N = 128 };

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
        if (image) {
            double w = CGImageGetWidth(image), h = CGImageGetHeight(image), s = MIN(N / w, N / h);
            CGContextDrawImage(_cx, CGRectMake((N - w * s) / 2, (N - h * s) / 2, w * s, h * s), image);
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
}

- (void)paintFrom:(NSPoint)a to:(NSPoint)b
{
    CGContextSaveGState(_cx);
    BOOL eraser = _tool == KPStampPaintEraser;
    NSColor *c = [(eraser ? [NSColor whiteColor] : _color) colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
    CGContextSetShouldAntialias(_cx, _tool == KPStampPaintBrush);
    CGContextSetRGBStrokeColor(_cx, c.redComponent, c.greenComponent, c.blueComponent, 1);
    CGContextSetLineWidth(_cx, _tool == KPStampPaintPencil ? 1.5 : eraser ? 10 : 6);
    CGContextSetLineCap(_cx, kCGLineCapRound);
    CGContextMoveToPoint(_cx, a.x, a.y);
    CGContextAddLineToPoint(_cx, b.x, b.y);
    CGContextStrokePath(_cx);
    CGContextRestoreGState(_cx);
    [self changed];
}

- (NSPoint)pixelAt:(NSEvent *)e
{
    NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
    return NSMakePoint(p.x * N / self.bounds.size.width, p.y * N / self.bounds.size.height);
}

- (void)mouseDown:(NSEvent *)e { [self saveUndo]; _last = [self pixelAt:e]; [self paintFrom:_last to:NSMakePoint(_last.x + 0.01, _last.y)]; }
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
