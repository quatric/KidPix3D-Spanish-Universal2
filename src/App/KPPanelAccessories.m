#import "KPPanelAccessories.h"

static NSButton *Check(NSString *title, NSRect f)
{
    NSButton *b = [NSButton checkboxWithTitle:title target:nil action:NULL];
    b.frame = f;
    return b;
}

@implementation KPExportAccessory {
    NSView *_view;
    NSDictionary *_types;
    id _movieType;
    int _dialogType;
    NSPopUpButton *_popup;
    NSButton *_include3D, *_reduce, *_iTunes;
}

- (instancetype)initWithTypes:(NSDictionary *)types movieType:(id)movieType dialogType:(int)dialogType
{
    if ((self = [super init])) {
        _types = [types retain];
        _movieType = [movieType retain];
        _dialogType = dialogType;
        _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 110)];
        _popup = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(10, 80, 220, 25) pullsDown:NO] autorelease];
        [_popup addItemsWithTitles:[[types allKeys] sortedArrayUsingSelector:@selector(compare:)]];
        _popup.target = self;
        _popup.action = @selector(popUpButtonDidPressed:);
        [_view addSubview:_popup];
        _include3D = Check(@"Include 3D", NSMakeRect(10, 54, 200, 18));
        _reduce = Check(@"Reduce Movie Size", NSMakeRect(10, 32, 200, 18));
        _iTunes = Check(@"Add to iTunes", NSMakeRect(10, 10, 200, 18));
        for (NSButton *b in @[_include3D, _reduce, _iTunes]) [_view addSubview:b];
        [self popUpButtonDidPressed:_popup];
    }
    return self;
}

- (NSView *)view { return _view; }

- (void)popUpButtonDidPressed:(id)sender
{
    id type = _types[_popup.titleOfSelectedItem];
    BOOL isMovie = [type isEqual:_movieType];
    if (_dialogType == 2 || _dialogType == 3) [self setMovieSettingsEnabled:isMovie];
    else if (_dialogType == 12 || _dialogType == 13) [self setAllEnable:isMovie];
}

- (void)setAllEnable:(BOOL)on
{
    _include3D.enabled = on;
    if (!on) _include3D.state = NSControlStateValueOff;
    [self setMovieSettingsEnabled:on];
}

- (void)setMovieSettingsEnabled:(BOOL)on
{
    _reduce.enabled = on;
    _iTunes.enabled = on;
    if (!on) { _reduce.state = NSControlStateValueOff; _iTunes.state = NSControlStateValueOff; }
}

- (void)selectTypeTitle:(NSString *)title { [_popup selectItemWithTitle:title]; [self popUpButtonDidPressed:_popup]; }
- (void)setInclude3D:(BOOL)on { _include3D.state = on; }
- (void)setReduceMovieSize:(BOOL)on { _reduce.state = on; }
- (void)setAddToITunes:(BOOL)on { _iTunes.state = on; }
- (BOOL)isInclude3DEnabled { return _include3D.isEnabled; }
- (BOOL)isMovieSettingsEnabled { return _reduce.isEnabled; }

- (NSDictionary *)outputOptions
{
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    d[@"include3D"] = @(_include3D.state == NSControlStateValueOn);
    d[@"reduceMovieSize"] = @(_reduce.state == NSControlStateValueOn);
    d[@"addToITunes"] = @(_iTunes.state == NSControlStateValueOn);
    id t = _types[_popup.titleOfSelectedItem];
    if (t) d[@"type"] = t;
    return d;
}

- (void)dealloc { [_view release]; [_types release]; [_movieType release]; [super dealloc]; }
@end

@implementation KPImportSoundAccessory {
    NSOpenPanel *_panel;
    NSDictionary *_types;
    NSView *_view;
    NSPopUpButton *_popup;
    NSButton *_add;
}

- (instancetype)initWithPanel:(NSOpenPanel *)panel types:(NSDictionary *)types
{
    if ((self = [super init])) {
        _panel = panel;
        _types = [types retain];
        _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 70)];
        _popup = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(10, 40, 220, 25) pullsDown:NO] autorelease];
        [_popup addItemWithTitle:@"All Available"];
        [_popup.menu addItem:[NSMenuItem separatorItem]];
        [_popup addItemsWithTitles:[[types allKeys] sortedArrayUsingSelector:@selector(compare:)]];
        _popup.target = self;
        _popup.action = @selector(enabledTypeDidChange:);
        [_view addSubview:_popup];
        _add = Check(@"Add to My Sounds library when importing", NSMakeRect(10, 10, 300, 18));
        [_view addSubview:_add];
        [self enabledTypeDidChange:_popup];
    }
    return self;
}

- (NSView *)view { return _view; }

- (void)enabledTypeDidChange:(id)sender
{
    NSInteger i = _popup.indexOfSelectedItem;
    if (i == 0) _panel.allowedFileTypes = [_types allValues];
    else { id t = _types[_popup.titleOfSelectedItem]; _panel.allowedFileTypes = t ? @[t] : @[]; }
}

- (void)selectTypeAtIndex:(NSInteger)i { [_popup selectItemAtIndex:i]; [self enabledTypeDidChange:_popup]; }
- (void)setAddToLibrary:(BOOL)on { _add.state = on; }
- (NSDictionary *)outputOptions { return @{@"addToLibrary": @(_add.state == NSControlStateValueOn)}; }
- (void)dealloc { [_view release]; [_types release]; [super dealloc]; }
@end

@implementation KPCheckboxAccessory {
    NSView *_view;
    NSButton *_box;
    NSString *_key;
}

- (instancetype)initWithTitle:(NSString *)t key:(NSString *)k
{
    if ((self = [super init])) {
        _key = [k copy];
        _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 36)];
        _box = Check(t, NSMakeRect(10, 9, 300, 18));
        [_view addSubview:_box];
    }
    return self;
}

+ (instancetype)garageBandAccessory { return [[[self alloc] initWithTitle:@"Add to My Sounds library when importing" key:@"addToLibrary"] autorelease]; }
+ (instancetype)saveAsTemplateAccessory { return [[[self alloc] initWithTitle:@"Add to Idea Machine" key:@"addToIdeaMachine"] autorelease]; }
- (NSView *)view { return _view; }
- (void)setChecked:(BOOL)on { _box.state = on; }
- (NSDictionary *)outputOptions { return @{_key: @(_box.state == NSControlStateValueOn)}; }
- (void)dealloc { [_view release]; [_key release]; [super dealloc]; }
@end
