#import "KPCanvasView.h"

@implementation KPCanvasView {
    CGContextRef _paint;
    NSSize _pixelSize;
    NSPoint _last;
    BOOL _dragging;
}

- (id)initWithFrame:(NSRect)frame size:(NSSize)pixelSize
{
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    _pixelSize = pixelSize;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    _paint = CGBitmapContextCreate(NULL, (size_t)pixelSize.width, (size_t)pixelSize.height, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextSetLineCap(_paint, kCGLineCapRound);
    CGContextSetLineJoin(_paint, kCGLineJoinRound);
    _tool = KPToolBrush;
    _color = [[NSColor colorWithCalibratedRed:0.9 green:0.1 blue:0.1 alpha:1] retain];
    _brushSize = 12;
    return self;
}

- (void)dealloc
{
    CGContextRelease(_paint);
    [_color release];
    [_backgroundImage release];
    [super dealloc];
}

- (BOOL)isFlipped
{
    return NO;
}

- (void)clear
{
    CGContextClearRect(_paint, CGRectMake(0, 0, _pixelSize.width, _pixelSize.height));
    [self setNeedsDisplay:YES];
}

// View points map to bitmap pixels by the ratio of the sizes.
- (CGPoint)bitmapPoint:(NSPoint)p
{
    NSSize size = [self bounds].size;
    return CGPointMake(p.x * _pixelSize.width / size.width, p.y * _pixelSize.height / size.height);
}

- (void)strokeFrom:(NSPoint)from to:(NSPoint)to
{
    CGPoint a = [self bitmapPoint:from], b = [self bitmapPoint:to];
    CGContextSaveGState(_paint);
    CGFloat width = _brushSize;
    if (_tool == KPToolEraser) {
        CGContextSetBlendMode(_paint, kCGBlendModeClear);
        width = _brushSize * 2;
    } else {
        NSColor *rgb = [_color colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
        CGFloat alpha = _tool == KPToolPencil ? 1.0 : 0.85;
        CGContextSetRGBStrokeColor(_paint, [rgb redComponent], [rgb greenComponent], [rgb blueComponent], alpha);
        if (_tool == KPToolPencil)
            width = 2;
    }
    CGContextSetLineWidth(_paint, width);
    CGContextMoveToPoint(_paint, a.x, a.y);
    CGContextAddLineToPoint(_paint, b.x, b.y);
    CGContextStrokePath(_paint);
    CGContextRestoreGState(_paint);
    [self setNeedsDisplay:YES];
}

- (NSColor *)paintColorAtPoint:(NSPoint)point
{
    CGPoint p = [self bitmapPoint:point];
    size_t x = (size_t)p.x, y = (size_t)p.y;
    if (x >= (size_t)_pixelSize.width || y >= (size_t)_pixelSize.height)
        return nil;
    const uint8_t *data = CGBitmapContextGetData(_paint);
    const uint8_t *pixel = data + (size_t)(_pixelSize.height - 1 - y) * CGBitmapContextGetBytesPerRow(_paint) + x * 4;
    CGFloat alpha = pixel[3] / 255.0;
    if (alpha == 0)
        return [NSColor colorWithDeviceRed:0 green:0 blue:0 alpha:0];
    return [NSColor colorWithDeviceRed:pixel[0] / 255.0 / alpha green:pixel[1] / 255.0 / alpha blue:pixel[2] / 255.0 / alpha alpha:alpha];
}

- (void)drawRect:(NSRect)dirty
{
    NSRect bounds = [self bounds];
    [[NSColor whiteColor] set];
    NSRectFill(bounds);
    if (_backgroundImage)
        [_backgroundImage drawInRect:bounds fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
    CGImageRef paint = CGBitmapContextCreateImage(_paint);
    CGContextDrawImage([[NSGraphicsContext currentContext] CGContext], NSRectToCGRect(bounds), paint);
    CGImageRelease(paint);
}

- (BOOL)acceptsFirstResponder
{
    return YES;
}

- (void)mouseDown:(NSEvent *)event
{
    _last = [self convertPoint:[event locationInWindow] fromView:nil];
    _dragging = YES;
    [self strokeFrom:_last to:_last];
}

- (void)mouseDragged:(NSEvent *)event
{
    if (!_dragging)
        return;
    NSPoint p = [self convertPoint:[event locationInWindow] fromView:nil];
    [self strokeFrom:_last to:p];
    _last = p;
}

- (void)mouseUp:(NSEvent *)event
{
    _dragging = NO;
}

@end
