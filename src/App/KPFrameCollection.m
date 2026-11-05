#import "KPPaths.h"
#import "KPFrameCollection.h"
#import "KPSheet.h"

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

@implementation KPMovieFramePicker {
    NSArray *_items, *_categories, *_tabItems;
    NSWindow *_window;
    NSTabView *_tabs;
    KPFrameCollectionView *_collection;
    NSScrollView *_scroll;
    BOOL _isSelected;
    int _selectedItemId;
    NSURL *_libraryURL;
}

- (instancetype)initWithFrameItems:(NSArray *)items categories:(NSArray *)categories
{
    if ((self = [super init])) {
        _items = [items copy];
        _categories = [categories copy];
        _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 520, 420) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                backing:NSBackingStoreBuffered defer:NO];
        _window.releasedWhenClosed = NO;
        _window.title = @"Frames";
        _scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 480, 320)];
        _scroll.hasVerticalScroller = YES;
        _collection = [[KPFrameCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 465, 320)];
        _collection.dataSource = self;
        _scroll.documentView = _collection;
        _tabs = [[[NSTabView alloc] initWithFrame:NSMakeRect(10, 50, 500, 360)] autorelease];
        _tabs.delegate = self;
        for (NSString *c in categories) {
            NSTabViewItem *t = [[[NSTabViewItem alloc] initWithIdentifier:c] autorelease];
            t.label = c;
            t.view = [[[NSView alloc] initWithFrame:NSMakeRect(0, 0, 480, 320)] autorelease];
            [_tabs addTabViewItem:t];
        }
        [_window.contentView addSubview:_tabs];
        NSButton *add = [NSButton buttonWithTitle:@"Add" target:self action:@selector(addFrame:)];
        add.frame = NSMakeRect(430, 12, 80, 28);
        add.keyEquivalent = @"\r";
        NSButton *cancel = [NSButton buttonWithTitle:KPLocalized(@"Cancel", @"Cancel") target:self action:@selector(cancel:)];
        cancel.frame = NSMakeRect(340, 12, 80, 28);
        [_window.contentView addSubview:add];
        [_window.contentView addSubview:cancel];
        if ([categories count]) [self selectTabNamed:categories[0]];
        [_window center];
    }
    return self;
}

- (NSWindow *)window { return _window; }

- (NSArray *)framesWithCategoryName:(NSString *)name
{
    NSMutableArray *out = [NSMutableArray array];
    for (KPFrameItem *i in _items) {
        if ([[i categoryName] isEqualToString:name] || ([name isEqualToString:@"Other Frames"] && ![i categoryName])) [out addObject:i];
    }
    return out;
}

- (NSArray *)selectedTabFrameItems { return _tabItems; }
- (NSUInteger)numberOfFrameItems { return [_tabItems count]; }
- (KPFrameItem *)frameItemAtIndex:(NSUInteger)i { return _tabItems[i]; }

- (void)selectTabNamed:(NSString *)name
{
    [_collection selectItemAtIndex:KPNoFrameSelected];      // willSelectTabViewItem
    [_tabItems release];
    _tabItems = nil;
    _tabItems = [[self framesWithCategoryName:name] retain];  // didSelectTabViewItem
    [_collection layout];
    if ([_tabItems count]) [_collection selectItemAtIndex:0];
    [_collection setNeedsDisplay:YES];
}

- (void)tabView:(NSTabView *)tv didSelectTabViewItem:(NSTabViewItem *)item
{
    item.view = _scroll;
    [self selectTabNamed:item.label];
}

- (void)selectItemAtIndex:(NSUInteger)i { [_collection selectItemAtIndex:i]; }

- (void)doubleClickedItemAtIndex:(NSUInteger)i { if (i != KPNoFrameSelected) [self addFrame:nil]; }

- (void)addFrame:(id)sender
{
    NSUInteger i = _collection.selectedItemIndex;
    if (i != KPNoFrameSelected) {
        KPFrameItem *it = _tabItems[i];
        _isSelected = YES;
        _selectedItemId = [it identifier];
        [_libraryURL release];
        _libraryURL = [[it libraryURL] retain];
    }
    [self finish];
}

- (void)cancel:(id)sender { _isSelected = NO; [self finish]; }

- (void)finish
{
    if ([NSApp modalWindow] == _window) [NSApp stopModalWithCode:_isSelected ? 1 : 0];
    [_window orderOut:nil];
}

- (NSDictionary *)outputOptions
{
    return @{@"RIsSelectedFrameKey": @(_isSelected), @"RSelectedFrameIdKey": @(_selectedItemId),
             @"RFrameLibraryURLKey": _libraryURL ?: (id)[NSNull null]};
}

- (NSInteger)runModal { return KPRunWindowSheet(_window); }

- (void)dealloc { [_items release]; [_categories release]; [_tabItems release]; [_window release]; [_collection release]; [_scroll release]; [_libraryURL release]; [super dealloc]; }

@end
