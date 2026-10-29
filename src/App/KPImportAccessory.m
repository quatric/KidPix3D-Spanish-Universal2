#import "KPImportAccessory.h"

@implementation KPImportAccessory {
    NSOpenPanel *_panel;
    NSDictionary *_types;
    NSSize _canvas;
    NSView *_view;
    NSImageView *_imagePreview;
    NSButton *_previewFlag, *_addToLibrary;
    NSPopUpButton *_typesButton;
    NSMatrix *_modes;
    NSURL *_previewURL;
    NSImage *_previewImage;
    int _mode;
}

+ (NSRect)destinationForImageSize:(NSSize)s canvasSize:(NSSize)c mode:(int)mode
{
    switch (mode) {
    case KPImportFit: {
        CGFloat k = MIN(c.width / s.width, c.height / s.height);
        NSSize d = NSMakeSize(s.width * k, s.height * k);
        return NSMakeRect((c.width - d.width) / 2, (c.height - d.height) / 2, d.width, d.height);
    }
    case KPImportCenter:
    case KPImportRepeat:
        return NSMakeRect((c.width - s.width) / 2, (c.height - s.height) / 2, s.width, s.height);
    default:
        return NSMakeRect(0, 0, c.width, c.height);
    }
}

- (instancetype)initWithPanel:(NSOpenPanel *)panel types:(NSDictionary *)types canvasSize:(NSSize)canvasSize
{
    if ((self = [super init])) {
        _panel = panel;
        _types = [types retain];
        _canvas = canvasSize;
        _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 420, 150)];
        _imagePreview = [[[NSImageView alloc] initWithFrame:NSMakeRect(10, 10, 160, 120)] autorelease];
        _imagePreview.imageFrameStyle = NSImageFrameGrayBezel;
        [_view addSubview:_imagePreview];
        _previewFlag = [NSButton checkboxWithTitle:@"Preview" target:self action:@selector(previewFlagButtonDidPress:)];
        _previewFlag.frame = NSMakeRect(180, 124, 100, 18);
        _previewFlag.state = NSControlStateValueOn;
        [_view addSubview:_previewFlag];
        _typesButton = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(250, 120, 160, 25) pullsDown:NO] autorelease];
        [_typesButton addItemWithTitle:@"All Available"];
        [_typesButton.menu addItem:[NSMenuItem separatorItem]];
        [_typesButton addItemsWithTitles:[[types allKeys] sortedArrayUsingSelector:@selector(compare:)]];
        _typesButton.target = self;
        _typesButton.action = @selector(availableTypesButtonDidPressed:);
        [_view addSubview:_typesButton];
        NSArray *labels = @[@"Stretch to fill canvas", @"Fill canvas without stretching", @"Center at original size", @"Repeat many times"];
        for (NSUInteger i = 0; i < 4; i++) {
            NSButton *r = [NSButton radioButtonWithTitle:labels[i] target:self action:@selector(modeChosen:)];
            r.tag = (NSInteger)i;
            r.state = i == 0 ? NSControlStateValueOn : NSControlStateValueOff;
            r.frame = NSMakeRect(180, 92 - 22 * i, 230, 18);
            [_view addSubview:r];
        }
        _addToLibrary = [NSButton checkboxWithTitle:@"Add to My Backgrounds library when importing" target:nil action:NULL];
        _addToLibrary.frame = NSMakeRect(180, 2, 230, 18);
        [_view addSubview:_addToLibrary];
        [self applyAllowedTypes:[_types allValues]];
    }
    return self;
}

- (NSView *)view { return _view; }
- (int)importMode { return _mode; }
- (BOOL)isNeedToAddToLibrary { return _addToLibrary.state == NSControlStateValueOn; }

- (void)applyAllowedTypes:(NSArray *)exts { if (_panel) _panel.allowedFileTypes = exts; }

- (void)modeChosen:(NSButton *)b { [self setImportMode:(int)b.tag]; }

- (void)setImportMode:(int)mode
{
    _mode = mode;
    [self refreshPreviewWithImageURL:_previewURL];
}

- (void)availableTypesButtonDidPressed:(id)sender { [self selectTypeAtIndex:_typesButton.indexOfSelectedItem]; }

- (void)selectTypeAtIndex:(NSInteger)i
{
    if (i == 0) [self applyAllowedTypes:[_types allValues]];
    else {
        [_typesButton selectItemAtIndex:i];
        id e = _types[_typesButton.titleOfSelectedItem];
        [self applyAllowedTypes:e ? @[e] : @[]];
    }
}

- (void)previewFlagButtonDidPress:(id)sender
{
    if (_previewFlag.state == NSControlStateValueOn) [self openPanelSelectionDidChangeToURL:_previewURL];
    else _imagePreview.image = nil;
}

- (void)openPanelSelectionDidChangeToURL:(NSURL *)url
{
    if (url != _previewURL) { [_previewURL release]; _previewURL = [url retain]; }
    if (_previewFlag.state == NSControlStateValueOn) [self refreshPreviewWithImageURL:url];
}

- (void)refreshPreviewWithImageURL:(NSURL *)url
{
    NSImage *src = url ? [[[NSImage alloc] initWithContentsOfURL:url] autorelease] : nil;
    [_previewImage release];
    _previewImage = nil;
    if (!src) { _imagePreview.image = nil; return; }
    NSImage *out = [[NSImage alloc] initWithSize:_canvas];
    [out lockFocus];
    [[NSColor whiteColor] drawSwatchInRect:NSMakeRect(0, 0, _canvas.width, _canvas.height)];
    NSRect d = [KPImportAccessory destinationForImageSize:src.size canvasSize:_canvas mode:_mode];
    if (_mode == KPImportRepeat) {
        // tiles run out in both directions from the centred one
        for (CGFloat y = d.origin.y - ceil(d.origin.y / d.size.height) * d.size.height; y < _canvas.height; y += d.size.height)
            for (CGFloat x = d.origin.x - ceil(d.origin.x / d.size.width) * d.size.width; x < _canvas.width; x += d.size.width)
                [src drawInRect:NSMakeRect(x, y, d.size.width, d.size.height)];
    } else [src drawInRect:d];
    [out unlockFocus];
    _previewImage = out;
    _imagePreview.image = out;
}

- (NSImage *)previewImage { return _previewImage; }

- (NSDictionary *)outputOptions
{
    return @{@"importMode": @(_mode), @"previewFlag": @(_previewFlag.state), @"addToLibrary": @([self isNeedToAddToLibrary])};
}

- (void)dealloc { [_types release]; [_view release]; [_previewURL release]; [_previewImage release]; [super dealloc]; }

@end
