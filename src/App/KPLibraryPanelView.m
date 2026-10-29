#import "KPLibraryPanelView.h"
#include "../QuickDraw/QDPixMap.h"

enum { KPPanelWidth = 260, KPPanelHeight = 24 + 16 * 22, KPPanelOrigin = 40 };

@implementation KPLibraryPanelView {
    RLibraryPanel *_panel;
    QDPixMap _pixels;
    QDGrafPort _port;
    void (^_choose)(int);
}

static void KPPanelChoose(void *user, int item)
{
    KPLibraryPanelView *view = (KPLibraryPanelView *)user;
    if (view->_choose) view->_choose(item);
}

- (instancetype)initWithList:(RLibraryList *)list categories:(const int *)categories tabTitles:(NSArray<NSString *> *)titles
                      onChoose:(void (^)(int))choose
{
    self = [super initWithFrame:NSMakeRect(0, 0, KPPanelWidth, KPPanelHeight)];
    if (!self) return nil;
    _choose = [choose copy];
    QDRect content, bounds;
    QDSetRect(&content, KPPanelOrigin, KPPanelOrigin, KPPanelOrigin + KPPanelWidth, KPPanelOrigin + KPPanelHeight);
    QDSetRect(&bounds, 0, 0, KPPanelWidth, KPPanelHeight);
    QDNewPixMap(&_pixels, &bounds);
    QDOpenPort(&_port, &_pixels);
    _panel = RLibraryPanelNewTabs(list, &content, "Library", categories, (int)[titles count], KPPanelChoose, self);   // one tab per title
    for (NSUInteger t = 0; t < [titles count]; t++)
        RLibraryPanelSetTabTitle(_panel, (int)t, [titles[t] UTF8String]);
    return self;
}

- (void)dealloc
{
    RLibraryPanelDispose(_panel);
    QDDisposePixMap(&_pixels);
    [_choose release];
    [super dealloc];
}

- (RLibraryPanel *)panel { return _panel; }
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }

- (void)drawRect:(NSRect)dirty
{
    RLibraryPanelDraw(_panel, &_port);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(_pixels.pixels, KPPanelWidth, KPPanelHeight, 8, _pixels.rowWords * 4, space, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    CGColorSpaceRelease(space);
    CGContextRef target = [[NSGraphicsContext currentContext] CGContext];
    CGContextSaveGState(target);
    CGContextTranslateCTM(target, 0, KPPanelHeight);   // the view is flipped, the image is not
    CGContextScaleCTM(target, 1, -1);
    CGContextDrawImage(target, CGRectMake(0, 0, KPPanelWidth, KPPanelHeight), image);
    CGContextRestoreGState(target);
    CGImageRelease(image);
}

- (int)drainEvents
{
    int taken = 0;
    QDEventRecord e;
    while (QDGetNextEvent(QDEveryEvent, &e))
        if (RLibraryPanelHandleEvent(_panel, &e)) taken++;
    [self setNeedsDisplay:YES];
    return taken;
}

- (void)mouseDown:(NSEvent *)event
{
    NSPoint p = [self convertPoint:[event locationInWindow] fromView:nil];
    QDPoint where = {(int16_t)(p.y + KPPanelOrigin), (int16_t)(p.x + KPPanelOrigin)};
    QDPostEvent(QDMouseDown, 0, where, 0, (uint32_t)([event timestamp] * 60.0));
    [self drainEvents];
}

- (void)keyDown:(NSEvent *)event
{
    NSString *chars = [event characters];
    unichar k = [chars length] ? [chars characterAtIndex:0] : 0;
    uint32_t message = k == NSUpArrowFunctionKey ? 30 : k == NSDownArrowFunctionKey ? 31 : (k == '\r' || k == 3) ? 13 : 0;
    if (!message) { [super keyDown:event]; return; }
    QDPoint nowhere = {0, 0};
    QDPostEvent(QDKeyDown, message, nowhere, 0, (uint32_t)([event timestamp] * 60.0));
    [self drainEvents];
}

- (void)scrollWheel:(NSEvent *)event
{
    // the wheel is the scroll bar's arrow: a press on the bar's top or bottom end
    NSRect b = [self bounds];
    QDPoint where = {(int16_t)(KPPanelOrigin + ([event scrollingDeltaY] > 0 ? 24 + 4 : b.size.height - 4)), (int16_t)(KPPanelOrigin + b.size.width - 8)};
    QDPostEvent(QDMouseDown, 0, where, 0, 0);
    [self drainEvents];
}

@end
