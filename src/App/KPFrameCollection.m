#import "KPFrameCollection.h"

@implementation KPFrameItem {
    int _id;
    NSURL *_url;
    NSImage *_image;
    NSString *_title, *_category;
    BOOL _selected;
    NSRect _frame;
}

- (instancetype)initWithId:(int)identifier libraryURL:(NSURL *)url image:(NSImage *)image title:(NSString *)title category:(NSString *)category
{
    if ((self = [super init])) {
        _id = identifier;
        _url = [url retain];
        _image = [image retain];
        _title = [title copy];
        _category = [category copy];
    }
    return self;
}

- (int)identifier { return _id; }
- (NSURL *)libraryURL { return _url; }
- (NSString *)title { return _title; }
- (NSString *)categoryName { return _category; }
- (NSImage *)frameImage { return _image; }
- (BOOL)isSelected { return _selected; }
- (void)setSelected:(BOOL)s { _selected = s; }
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)f { _frame = f; }

- (NSComparisonResult)compareTitles:(KPFrameItem *)o
{
    return [_title compare:o->_title options:NSCaseInsensitiveSearch | NSNumericSearch];
}

- (void)draw
{
    NSRect r = NSInsetRect(_frame, 6, 6);
    if (_selected) {
        [[NSColor selectedControlColor] set];
        [[NSBezierPath bezierPathWithRoundedRect:_frame xRadius:6 yRadius:6] fill];
    }
    NSRect pic = NSMakeRect(r.origin.x, r.origin.y, r.size.width, r.size.height - 18);
    [_image drawInRect:pic fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
    NSDictionary *a = @{NSFontAttributeName: [NSFont systemFontOfSize:11],
                        NSForegroundColorAttributeName: _selected ? [NSColor alternateSelectedControlTextColor] : [NSColor textColor]};
    NSSize ts = [_title sizeWithAttributes:a];
    [_title drawAtPoint:NSMakePoint(NSMidX(_frame) - ts.width / 2, NSMaxY(_frame) - 18) withAttributes:a];
}

- (void)dealloc { [_url release]; [_image release]; [_title release]; [_category release]; [super dealloc]; }
@end

@implementation KPFrameCollectionView {
    NSUInteger _selectedItemIndex;
}
@synthesize dataSource, selectedItemIndex = _selectedItemIndex;

- (instancetype)initWithFrame:(NSRect)f
{
    if ((self = [super initWithFrame:f])) _selectedItemIndex = KPNoFrameSelected;
    return self;
}

- (BOOL)isFlipped { return YES; }
- (CGFloat)frameItemHeight { return 112; }
- (CGFloat)frameItemWidth { return 140; }

- (NSUInteger)columns
{
    NSRect r = self.enclosingScrollView ? self.enclosingScrollView.contentView.frame : self.frame;
    NSUInteger c = (NSUInteger)MAX(0, r.size.width / [self frameItemWidth]);
    return c ? c : 1;       // the original divides by it unguarded
}

- (NSUInteger)numberOfRows
{
    NSUInteger c = [self columns];
    return ([dataSource numberOfFrameItems] + c - 1) / c;
}

- (void)layout
{
    NSUInteger c = [self columns], n = [dataSource numberOfFrameItems];
    CGFloat w = [self frameItemWidth], h = [self frameItemHeight];
    for (NSUInteger i = 0; i < n; i++)
        [[dataSource frameItemAtIndex:i] setFrame:NSMakeRect((i % c) * w, (i / c) * h, w, h)];
}

- (NSRect)requiredFrame
{
    NSRect f = self.frame;
    f.size.height = [self numberOfRows] * [self frameItemHeight];
    return f;
}

- (void)drawRect:(NSRect)dirty
{
    NSUInteger n = [dataSource numberOfFrameItems];
    for (NSUInteger i = 0; i < n; i++) {
        KPFrameItem *it = [dataSource frameItemAtIndex:i];
        if (NSIntersectsRect(it.frame, dirty)) [it draw];
    }
}

- (void)selectItemAtIndex:(NSUInteger)index
{
    if (_selectedItemIndex == index) return;
    if (_selectedItemIndex != KPNoFrameSelected) {
        KPFrameItem *old = [dataSource frameItemAtIndex:_selectedItemIndex];
        [old setSelected:NO];
        [self setNeedsDisplayInRect:old.frame];
    }
    _selectedItemIndex = index;
    if (index != KPNoFrameSelected) {
        KPFrameItem *it = [dataSource frameItemAtIndex:index];
        [it setSelected:YES];
        [self setNeedsDisplayInRect:it.frame];
    }
}

- (void)mouseDown:(NSEvent *)e
{
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    NSUInteger n = [dataSource numberOfFrameItems];
    for (NSUInteger i = 0; i < n; i++) {
        if (NSPointInRect(p, [[dataSource frameItemAtIndex:i] frame])) {
            [self selectItemAtIndex:i];
            if (e.clickCount == 2 && [dataSource respondsToSelector:@selector(doubleClickedItemAtIndex:)]) [dataSource doubleClickedItemAtIndex:i];
            return;
        }
    }
}

- (void)setFrameSize:(NSSize)s { [super setFrameSize:s]; [self layout]; [self setNeedsDisplay:YES]; }
- (void)viewDidMoveToSuperview { [super viewDidMoveToSuperview]; [self layout]; }

@end
