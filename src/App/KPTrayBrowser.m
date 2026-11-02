#import "KPTrayBrowser.h"

static const CGFloat kThumb = 48, kGap = 6, kRow = 17;

@implementation KPTrayBrowser {
    NSRect _list, _grid;
    NSArray *_images;
    NSArray *_names;
    CGFloat _listScroll, _gridScroll;      // how far each part is scrolled (rows of the list down, columns of the grid across)
    NSInteger _hover;
}
@synthesize categories = _categories, selectedCategory = _selectedCategory, categoryHandler, itemHandler;

- (instancetype)initWithFrame:(NSRect)frame listRect:(NSRect)listRect gridRect:(NSRect)gridRect
{
    if (!(self = [super initWithFrame:frame])) return nil;
    _list = listRect;
    _grid = gridRect;
    _hover = -1;
    return self;
}

- (void)dealloc { [_categories release]; [_images release]; [_names release]; [categoryHandler release]; [itemHandler release]; [super dealloc]; }
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }

- (void)setCategories:(NSArray<NSString *> *)c { [_categories release]; _categories = [c copy]; _listScroll = 0; [self setNeedsDisplay:YES]; }
- (void)setSelectedCategory:(NSInteger)i { _selectedCategory = i; [self setNeedsDisplay:YES]; }
- (void)setThumbnails:(NSArray *)images names:(NSArray<NSString *> *)names
{
    [_images release]; _images = [images copy];
    [_names release]; _names = [names copy];
    _gridScroll = 0;
    [self setNeedsDisplay:YES];
}
- (NSInteger)itemCount { return (NSInteger)[_images count]; }

// The grid fills its rows top to bottom, then the next column: it scrolls across, as the tray is wide and low.
- (NSInteger)rows { return MAX(1, (NSInteger)((_grid.size.height + kGap) / (kThumb + kGap))); }
- (NSRect)rectForItem:(NSInteger)i
{
    NSInteger rows = [self rows];
    CGFloat x = _grid.origin.x + (i / rows) * (kThumb + kGap) - _gridScroll, y = _grid.origin.y + (i % rows) * (kThumb + kGap);
    NSRect r = NSMakeRect(x, y, kThumb, kThumb);
    return NSContainsRect(NSInsetRect(_grid, -1, -1), r) ? r : NSZeroRect;
}
- (NSRect)rectForCategory:(NSInteger)i
{
    NSRect r = NSMakeRect(_list.origin.x, _list.origin.y + i * kRow - _listScroll, _list.size.width, kRow);
    return NSContainsRect(NSInsetRect(_list, 0, -1), r) ? r : NSZeroRect;
}

- (void)drawRect:(NSRect)dirty
{
    NSDictionary *plain = @{NSFontAttributeName: [NSFont boldSystemFontOfSize:12], NSForegroundColorAttributeName: [NSColor colorWithDeviceRed:0.12 green:0.16 blue:0.42 alpha:1]};
    NSDictionary *chosen = @{NSFontAttributeName: [NSFont boldSystemFontOfSize:12], NSForegroundColorAttributeName: [NSColor whiteColor]};
    [NSGraphicsContext saveGraphicsState];
    NSRectClip(_list);
    for (NSInteger i = 0; i < (NSInteger)[_categories count]; i++) {
        NSRect r = NSMakeRect(_list.origin.x, _list.origin.y + i * kRow - _listScroll, _list.size.width, kRow);
        if (!NSIntersectsRect(r, _list)) continue;
        if (i == _selectedCategory) {
            [[NSColor colorWithDeviceRed:0.2 green:0.3 blue:0.75 alpha:1] setFill];
            [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(r, 1, 1) xRadius:6 yRadius:6] fill];
        }
        [_categories[i] drawInRect:NSInsetRect(r, 8, 1) withAttributes:i == _selectedCategory ? chosen : plain];
    }
    [NSGraphicsContext restoreGraphicsState];
    [NSGraphicsContext saveGraphicsState];
    NSRectClip(_grid);
    CGContextRef c = [[NSGraphicsContext currentContext] CGContext];
    NSInteger rows = [self rows];
    for (NSInteger i = 0; i < (NSInteger)[_images count]; i++) {
        NSRect r = NSMakeRect(_grid.origin.x + (i / rows) * (kThumb + kGap) - _gridScroll, _grid.origin.y + (i % rows) * (kThumb + kGap), kThumb, kThumb);
        if (!NSIntersectsRect(r, _grid)) continue;
        [[NSColor colorWithDeviceWhite:1 alpha:i == _hover ? 0.9 : 0.55] setFill];
        [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(r, -2, -2) xRadius:5 yRadius:5] fill];
        CGImageRef img = (CGImageRef)_images[i];
        if ((id)img == [NSNull null]) continue;
        CGFloat w = CGImageGetWidth(img), h = CGImageGetHeight(img), k = MIN(kThumb / w, kThumb / h);
        CGContextSaveGState(c);
        CGContextTranslateCTM(c, NSMidX(r), NSMidY(r));
        CGContextScaleCTM(c, 1, -1);      // the view is flipped: the thumbnail right way up
        CGContextDrawImage(c, CGRectMake(-w * k / 2, -h * k / 2, w * k, h * k), img);
        CGContextRestoreGState(c);
    }
    [NSGraphicsContext restoreGraphicsState];
}

// Presses outside the list and the grid go to the console under the browser (the tray's tabs and buttons).
- (NSView *)hitTest:(NSPoint)p
{
    NSPoint q = [self convertPoint:p fromView:self.superview];
    return NSPointInRect(q, _list) || NSPointInRect(q, _grid) ? self : nil;
}

- (void)mouseDown:(NSEvent *)e
{
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    for (NSInteger i = 0; i < (NSInteger)[_categories count]; i++)
        if (NSPointInRect(p, [self rectForCategory:i])) {
            self.selectedCategory = i;
            if (categoryHandler) categoryHandler(i);
            return;
        }
    for (NSInteger i = 0; i < (NSInteger)[_images count]; i++)
        if (NSPointInRect(p, [self rectForItem:i])) {
            if (itemHandler) itemHandler(i);
            return;
        }
}

- (void)scrollWheel:(NSEvent *)e
{
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    CGFloat d = fabs(e.scrollingDeltaX) > fabs(e.scrollingDeltaY) ? -e.scrollingDeltaX : -e.scrollingDeltaY;
    if (!e.hasPreciseScrollingDeltas) d *= 12;
    if (NSPointInRect(p, _list)) {
        CGFloat most = MAX(0, [_categories count] * kRow - _list.size.height);
        _listScroll = MIN(most, MAX(0, _listScroll + d));
    } else {
        NSInteger rows = [self rows], cols = ((NSInteger)[_images count] + rows - 1) / rows;
        CGFloat most = MAX(0, cols * (kThumb + kGap) - kGap - _grid.size.width);
        _gridScroll = MIN(most, MAX(0, _gridScroll + d));
    }
    [self setNeedsDisplay:YES];
}

- (void)updateTrackingAreas
{
    for (NSTrackingArea *t in [[self.trackingAreas copy] autorelease]) [self removeTrackingArea:t];
    [self addTrackingArea:[[[NSTrackingArea alloc] initWithRect:_grid options:NSTrackingMouseMoved | NSTrackingMouseEnteredAndExited | NSTrackingActiveInActiveApp owner:self userInfo:nil] autorelease]];
    [super updateTrackingAreas];
}
- (void)mouseMoved:(NSEvent *)e
{
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    NSInteger h = -1;
    for (NSInteger i = 0; i < (NSInteger)[_images count] && h < 0; i++) if (NSPointInRect(p, [self rectForItem:i])) h = i;
    if (h != _hover) { _hover = h; [self setNeedsDisplayInRect:_grid]; }
    if (h >= 0 && h < (NSInteger)[_names count]) self.toolTip = _names[h];
}
- (void)mouseExited:(NSEvent *)e { _hover = -1; [self setNeedsDisplayInRect:_grid]; }
@end
