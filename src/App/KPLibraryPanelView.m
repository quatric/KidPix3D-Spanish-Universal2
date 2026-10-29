#import "KPLibraryPanelView.h"
#include "../QuickDraw/QDPixMap.h"
#import "../MHK/MHKPlayer.h"

// A frame of a 'tSCR' script of the original's tool panel art (Tp.MHK) as an image, nil when it cannot be drawn.
static NSImage *KPChromeImage(MHKArchive *archive, uint16_t script)
{
    MHKPlayer *player = archive ? MHKPlayerCreate(archive, script) : NULL;
    if (!player) return nil;
    CGSize size = MHKPlayerSize(player);
    NSImage *result = nil;
    if (size.width >= 1 && size.height >= 1 && size.width < 2000 && size.height < 2000) {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef context = CGBitmapContextCreate(NULL, (size_t)size.width, (size_t)size.height, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(space);
        MHKPlayerDrawFrame(player, 0, context);
        CGImageRef image = CGBitmapContextCreateImage(context);
        CGContextRelease(context);
        result = [[[NSImage alloc] initWithCGImage:image size:NSMakeSize(size.width, size.height)] autorelease];
        CGImageRelease(image);
    }
    MHKPlayerFree(player);
    return result;
}

enum { KPPanelWidth = 260, KPPanelHeight = 24 + 16 * 22, KPPanelOrigin = 40 };

@implementation KPLibraryPanelView {
    RLibraryPanel *_panel;
    QDPixMap _pixels;
    QDGrafPort _port;
    void (^_choose)(int);
    NSImage *_bar, *_tabNormal, *_tabLocked;   // MBTN 18901 of Tp.MHK: the bar (tSCR 18289) and a tab (18290, locked 18315)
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
    [self loadChrome];
    return self;
}

// The panels' own tab art: MBTN 18901 (`FUN_0018e764`) names tSCR 18289 for the bar and 18290 and 18315 for a tab (normal and locked).
// Needs the original's Tp.MHK (the app's Resources folder, or KP3D_RESOURCES); without it the tabs stay plain shapes.
- (void)loadChrome
{
    NSMutableArray *folders = [NSMutableArray array];
    if ([[NSBundle mainBundle] resourcePath]) [folders addObject:[[NSBundle mainBundle] resourcePath]];
    if (getenv("KP3D_RESOURCES")) [folders addObject:[NSString stringWithUTF8String:getenv("KP3D_RESOURCES")]];
    for (NSString *folder in folders) {
        NSString *path = [folder stringByAppendingPathComponent:@"en.lproj/Data/Tools/Tp.MHK"];
        MHKArchive *archive = MHKArchiveOpen([path fileSystemRepresentation]);
        if (!archive) continue;
        _bar = [KPChromeImage(archive, 18289) retain];
        _tabNormal = [KPChromeImage(archive, 18290) retain];
        _tabLocked = [KPChromeImage(archive, 18315) retain];
        MHKArchiveClose(archive);
        if (_bar && _tabNormal && _tabLocked) {
            _panel->skipTabs = 1;
            return;
        }
        [_bar release]; [_tabNormal release]; [_tabLocked release];
        _bar = _tabNormal = _tabLocked = nil;
    }
}

- (BOOL)hasChrome { return _panel && _panel->skipTabs; }

- (void)drawChrome
{
    int tabs = _panel->tabCount;
    NSRect strip = NSMakeRect(0, 0, KPPanelWidth, RLibraryPanelTabHeight);
    [_bar drawInRect:strip fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
    NSDictionary *attributes = @{NSFontAttributeName: [NSFont systemFontOfSize:10], NSForegroundColorAttributeName: [NSColor blackColor]};
    for (int t = 0; t < tabs; t++) {
        NSRect r = NSMakeRect(t * KPPanelWidth / tabs, 0, KPPanelWidth / tabs, RLibraryPanelTabHeight);
        NSImage *piece = _panel->list->tab == t ? _tabLocked : _tabNormal;
        [piece drawInRect:r fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
        NSString *title = [NSString stringWithUTF8String:_panel->tabTitles[t]];
        NSSize ts = [title sizeWithAttributes:attributes];
        [title drawAtPoint:NSMakePoint(NSMinX(r) + MAX(2, (r.size.width - ts.width) / 2), (RLibraryPanelTabHeight - ts.height) / 2) withAttributes:attributes];
    }
}

- (void)dealloc
{
    [_bar release]; [_tabNormal release]; [_tabLocked release];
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
    if (self.hasChrome) [self drawChrome];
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
