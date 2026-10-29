#import "KPSlideListView.h"

static const CGFloat kThumbW = 96, kPad = 10, kCaption = 18;

@implementation KPSlideListView {
    KPSlideShow *_show;
    NSInteger _selected;
    NSInteger _dragFrom;           // the slide being dragged, -1 when none
    NSPoint _dragStart, _dragAt;
    BOOL _dragging;
    void (^_openHandler)(NSUInteger);
    void (^_changeHandler)(void);
}

- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show
{
    if ((self = [super initWithFrame:frame])) { _show = [show retain]; _selected = -1; _dragFrom = -1; }
    return self;
}

- (void)dealloc
{
    [_show release];
    [_openHandler release];
    [_changeHandler release];
    [super dealloc];
}

- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isFlipped { return YES; }
- (NSInteger)selectedIndex { return _selected; }
- (void)setSelectedIndex:(NSInteger)index
{
    _selected = index >= 0 && (NSUInteger)index < [_show count] ? index : -1;
    [self setNeedsDisplay:YES];
}
- (void (^)(NSUInteger))openHandler { return _openHandler; }
- (void)setOpenHandler:(void (^)(NSUInteger))handler { [_openHandler release]; _openHandler = [handler copy]; }
- (void (^)(void))changeHandler { return _changeHandler; }
- (void)setChangeHandler:(void (^)(void))handler { [_changeHandler release]; _changeHandler = [handler copy]; }

// every slide's cell is as tall as the first page's shape at the thumbnail width (4:3 when empty)
- (CGFloat)thumbHeight
{
    CGImageRef first = [_show pageAtIndex:0];
    return first && CGImageGetWidth(first) ? round(kThumbW * (double)CGImageGetHeight(first) / (double)CGImageGetWidth(first)) : 72;
}

- (NSRect)rectForSlide:(NSUInteger)index
{
    return NSMakeRect(kPad + index * (kThumbW + kPad), kPad, kThumbW, [self thumbHeight]);
}

- (NSSize)contentSize { return NSMakeSize(kPad + [_show count] * (kThumbW + kPad), 2 * kPad + [self thumbHeight] + kCaption); }

- (NSInteger)slideAtPoint:(NSPoint)p
{
    for (NSUInteger i = 0; i < [_show count]; i++) {
        NSRect r = [self rectForSlide:i];
        if (NSPointInRect(p, NSMakeRect(r.origin.x, r.origin.y, r.size.width, r.size.height + kCaption))) return (NSInteger)i;
    }
    return -1;
}

- (NSUInteger)dropIndexForPoint:(NSPoint)p
{
    double slot = (p.x - kPad / 2.0) / (kThumbW + kPad);       // slides before the point's halfway
    return (NSUInteger)MAX(0, MIN((double)[_show count], floor(slot + 0.5)));
}

- (void)mouseDown:(NSEvent *)event
{
    [[self window] makeFirstResponder:self];
    NSPoint p = [self convertPoint:[event locationInWindow] fromView:nil];
    NSInteger hit = [self slideAtPoint:p];
    self.selectedIndex = hit;
    _dragFrom = hit;
    _dragStart = _dragAt = p;
    _dragging = NO;
    if (hit >= 0 && [event clickCount] >= 2 && _openHandler) { _dragFrom = -1; _openHandler((NSUInteger)hit); }
}

- (void)mouseDragged:(NSEvent *)event
{
    if (_dragFrom < 0) return;
    _dragAt = [self convertPoint:[event locationInWindow] fromView:nil];
    if (hypot(_dragAt.x - _dragStart.x, _dragAt.y - _dragStart.y) > 4) _dragging = YES;
    [self setNeedsDisplay:YES];
}

- (void)mouseUp:(NSEvent *)event
{
    if (_dragFrom >= 0 && _dragging) {
        NSUInteger drop = [self dropIndexForPoint:[self convertPoint:[event locationInWindow] fromView:nil]];
        NSUInteger from = (NSUInteger)_dragFrom;
        if (drop != from && drop != from + 1 && [_show movePage:from before:drop]) {
            _selected = (NSInteger)(drop > from ? drop - 1 : drop);
            if (_changeHandler) _changeHandler();
        }
    }
    _dragFrom = -1;
    _dragging = NO;
    [self setNeedsDisplay:YES];
}

- (void)keyDown:(NSEvent *)event
{
    NSString *chars = [event characters];
    unichar k = [chars length] ? [chars characterAtIndex:0] : 0;
    if ((k == NSDeleteFunctionKey || k == 0x7f || k == 8) && _selected >= 0) {
        NSUInteger at = (NSUInteger)_selected;
        if ([_show removePageAtIndex:at]) {
            _selected = [_show count] ? (NSInteger)MIN(at, [_show count] - 1) : -1;
            if (_changeHandler) _changeHandler();
            [self setNeedsDisplay:YES];
        }
    } else if ((k == 'd' || k == 'D') && _selected >= 0) {                 // a copy of the selected slide (time and sound too) right after it
        NSUInteger at = (NSUInteger)_selected;
        NSData *sound = [[[_show soundSamplesAtIndex:at] retain] autorelease];
        unsigned rate = [_show soundRateAtIndex:at];
        if ([_show insertPage:[_show pageAtIndex:at] seconds:[_show secondsAtIndex:at] atIndex:at + 1]) {
            if ([sound length]) [_show setSoundSamples:[sound bytes] count:[sound length] / sizeof(int16_t) rate:rate atIndex:at + 1];
            _selected = (NSInteger)at + 1;
            if (_changeHandler) _changeHandler();
            [self setNeedsDisplay:YES];
        }
    } else if ((k == '+' || k == '=' || k == '-') && _selected >= 0) {      // half a second more or less for the selected slide
        double seconds = [_show secondsAtIndex:(NSUInteger)_selected] + (k == '-' ? -0.5 : 0.5);
        if ([_show setSeconds:seconds atIndex:(NSUInteger)_selected]) { if (_changeHandler) _changeHandler(); [self setNeedsDisplay:YES]; }
    } else if (k == NSLeftArrowFunctionKey && [_show count]) self.selectedIndex = _selected > 0 ? _selected - 1 : 0;
    else if (k == NSRightArrowFunctionKey && [_show count]) self.selectedIndex = MIN(_selected + 1, (NSInteger)[_show count] - 1);
    else [super keyDown:event];
}

- (void)drawRect:(NSRect)dirty
{
    [[NSColor colorWithCalibratedWhite:0.82 alpha:1] set];
    NSRectFill([self bounds]);
    CGContextRef cx = [[NSGraphicsContext currentContext] CGContext];
    for (NSUInteger i = 0; i < [_show count]; i++) {
        NSRect r = [self rectForSlide:i];
        [[NSColor whiteColor] set];
        NSRectFill(r);
        CGImageRef image = [_show pageAtIndex:i];
        if (image) {
            CGContextSaveGState(cx);
            CGContextTranslateCTM(cx, r.origin.x, r.origin.y + r.size.height);          // the view is flipped: draw the image upright
            CGContextScaleCTM(cx, 1, -1);
            CGContextDrawImage(cx, CGRectMake(0, 0, r.size.width, r.size.height), image);
            CGContextRestoreGState(cx);
        }
        [[NSColor colorWithCalibratedWhite:0.35 alpha:1] set];
        NSFrameRect(r);
        NSString *caption = [NSString stringWithFormat:@"%lu  %gs%@", (unsigned long)i + 1, [_show secondsAtIndex:i], [_show hasSoundAtIndex:i] ? @"  ♪" : @""];
        [caption drawAtPoint:NSMakePoint(r.origin.x, r.origin.y + r.size.height + 2) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:10]}];
        if ((NSInteger)i == _selected) {
            [[NSColor selectedControlColor] set];
            NSFrameRectWithWidth(NSInsetRect(r, -3, -3), 3);
        }
    }
    if (_dragging && _dragFrom >= 0) {   // the gap the slide would drop into
        NSUInteger drop = [self dropIndexForPoint:_dragAt];
        [[NSColor blackColor] set];
        NSRectFill(NSMakeRect(kPad / 2.0 + drop * (kThumbW + kPad) - 1, kPad - 4, 3, [self thumbHeight] + 8));
    }
}

@end
