#import "KPToonView.h"

@implementation KPToonView {
    MHKSWF *_swf;
    MHK3DA *_toon;
    size_t _frame;
    NSTimer *_timer;
    double _rate;
}

- (void)reset
{
    [self stop];
    MHKSWFFree(_swf);
    MHK3DAFree(_toon);
    _swf = NULL;
    _toon = NULL;
    _frame = 0;
}

- (void)startTimer
{
    _timer = [[NSTimer scheduledTimerWithTimeInterval:1.0 / MAX(_rate, 1.0) target:self selector:@selector(advance) userInfo:nil repeats:YES] retain];
    [self setNeedsDisplay:YES];
}

- (void)playSWF:(MHKSWF *)swf
{
    [self reset];
    _swf = swf;
    _rate = swf ? MHKSWFFrameRate(swf) : 0;
    if (swf)
        [self startTimer];
}

- (void)play3D:(MHK3DA *)toon framesPerSecond:(double)rate
{
    [self reset];
    _toon = toon;
    _rate = rate;
    if (toon)
        [self startTimer];
}

- (size_t)currentFrame { return _frame; }
- (size_t)frameCount { return _swf ? MHKSWFFrameCount(_swf) : _toon ? MHK3DAFrameCount(_toon) : 0; }

- (void)advance
{
    size_t count = [self frameCount];
    if (!count)
        return;
    _frame = (_frame + 1) % count;
    [self setNeedsDisplay:YES];
}

- (void)stop
{
    [_timer invalidate];
    [_timer release];
    _timer = nil;
}

- (void)drawRect:(NSRect)dirty
{
    CGContextRef context = [[NSGraphicsContext currentContext] CGContext];
    if (_swf) {
        double w, h, r, g, b;
        MHKSWFSize(_swf, &w, &h);
        MHKSWFBackground(_swf, &r, &g, &b);
        CGContextSetRGBFillColor(context, r, g, b, 1);
        CGContextFillRect(context, NSRectToCGRect([self bounds]));
        double scale = MIN([self bounds].size.width / w, [self bounds].size.height / h);
        CGContextSaveGState(context);
        CGContextTranslateCTM(context, ([self bounds].size.width - w * scale) / 2, ([self bounds].size.height - h * scale) / 2);
        MHKSWFDrawFrame(_swf, _frame, context, scale);
        CGContextRestoreGState(context);
    } else if (_toon) {
        CGContextSetRGBFillColor(context, 1, 1, 1, 1);
        CGContextFillRect(context, NSRectToCGRect([self bounds]));
        CGImageRef image = MHK3DACreateImage(_toon, _frame, 0);
        if (image) {
            double w = CGImageGetWidth(image), h = CGImageGetHeight(image);
            double scale = MIN([self bounds].size.width / w, [self bounds].size.height / h);
            CGContextDrawImage(context, CGRectMake(([self bounds].size.width - w * scale) / 2, ([self bounds].size.height - h * scale) / 2, w * scale, h * scale), image);
            CGImageRelease(image);
        }
    }
}

- (void)dealloc
{
    [self reset];
    [super dealloc];
}

@end
