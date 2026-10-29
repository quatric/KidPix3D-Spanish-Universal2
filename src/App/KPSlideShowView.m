#import "KPSlideShowView.h"

static const double kFadeSeconds = 0.4;

@implementation KPSlideShowView {
    KPSlideShow *_show;
    NSUInteger _index;
    double _elapsed;
    BOOL _paused, _finished, _loops;
    NSTimer *_timer;
    void (^_stopHandler)(void);
}

- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show
{
    if ((self = [super initWithFrame:frame])) _show = [show retain];
    return self;
}

- (void)dealloc
{
    [_timer invalidate];
    [_show release];
    [_stopHandler release];
    [super dealloc];
}

- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isFlipped { return NO; }
- (NSUInteger)currentIndex { return _index; }
- (double)slideElapsed { return _elapsed; }
- (BOOL)loops { return _loops; }
- (void)setLoops:(BOOL)on { _loops = on; }
- (BOOL)paused { return _paused; }
- (void)setPaused:(BOOL)on { _paused = on; }
- (BOOL)finished { return _finished; }
- (void (^)(void))stopHandler { return _stopHandler; }
- (void)setStopHandler:(void (^)(void))handler { [_stopHandler release]; _stopHandler = [handler copy]; }

- (BOOL)hasNext { return _index + 1 < [_show count] || (_loops && [_show count] > 1); }

- (double)fade
{
    if (![self hasNext] || _finished) return 0;
    double left = [_show secondsAtIndex:_index] - _elapsed;
    return left >= kFadeSeconds ? 0 : MAX(0, MIN(1, 1 - left / kFadeSeconds));
}

- (void)finish
{
    _finished = YES;
    [self stop];
    if (_stopHandler) _stopHandler();
}

- (void)tickBy:(double)seconds
{
    if (_paused || _finished || ![_show count] || seconds <= 0) return;
    _elapsed += seconds;
    while (!_finished && _elapsed >= [_show secondsAtIndex:_index]) {
        _elapsed -= [_show secondsAtIndex:_index];
        if ([self hasNext]) _index = (_index + 1) % [_show count];
        else { _elapsed = [_show secondsAtIndex:_index]; [self finish]; }
    }
    [self setNeedsDisplay:YES];
}

- (void)nextSlide
{
    if (_finished || ![self hasNext]) return;
    _index = (_index + 1) % [_show count];
    _elapsed = 0;
    [self setNeedsDisplay:YES];
}

- (void)previousSlide
{
    if (_finished) return;
    if (_index > 0) _index--;
    else if (_loops && [_show count] > 1) _index = [_show count] - 1;
    _elapsed = 0;
    [self setNeedsDisplay:YES];
}

- (void)start
{
    if (_timer || _finished) return;
    _timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30 target:self selector:@selector(timerTick:) userInfo:nil repeats:YES];
}

- (void)stop { [_timer invalidate]; _timer = nil; }
- (void)timerTick:(NSTimer *)timer { [self tickBy:1.0 / 30]; }

- (void)keyDown:(NSEvent *)event
{
    NSString *chars = [event characters];
    unichar k = [chars length] ? [chars characterAtIndex:0] : 0;
    if (k == ' ' || k == NSRightArrowFunctionKey) [self nextSlide];
    else if (k == NSLeftArrowFunctionKey) [self previousSlide];
    else if (k == 'p' || k == 'P') _paused = !_paused;
    else if (k == 27) { [self stop]; if (_stopHandler) _stopHandler(); }
    else [super keyDown:event];
}

static void DrawFitted(CGContextRef cx, CGImageRef image, NSRect bounds, CGFloat alpha)
{
    if (!image) return;
    double iw = (double)CGImageGetWidth(image), ih = (double)CGImageGetHeight(image), scale = MIN(bounds.size.width / iw, bounds.size.height / ih);
    CGContextSetAlpha(cx, alpha);
    CGContextDrawImage(cx, CGRectMake((bounds.size.width - iw * scale) / 2, (bounds.size.height - ih * scale) / 2, iw * scale, ih * scale), image);
    CGContextSetAlpha(cx, 1);
}

- (void)drawRect:(NSRect)dirty
{
    NSRect bounds = [self bounds];
    [[NSColor blackColor] set];
    NSRectFill(bounds);
    CGContextRef cx = [[NSGraphicsContext currentContext] CGContext];
    DrawFitted(cx, [_show pageAtIndex:_index], bounds, 1);
    double fade = [self fade];
    if (fade > 0) DrawFitted(cx, [_show pageAtIndex:(_index + 1) % [_show count]], bounds, (CGFloat)fade);
}

@end
