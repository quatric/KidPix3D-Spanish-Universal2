#import "KPPaths.h"
#import "KPChooseFileDialog.h"
#import "../MHK/MHK.h"
#import "../MHK/MHKImage.h"
#import "KPSheet.h"

@implementation KPChooseFileDialog {
    NSString *_title;
    NSURL *_directory, *_selected;
    NSArray *_names;
    NSWindow *_window;
    NSTableView *_table;
    NSButton *_openButton;
    NSImageView *_preview;
}

- (instancetype)initWithTitle:(NSString *)title searchDirectory:(NSURL *)directory
{
    if ((self = [super init])) {
        _title = [title copy];
        _directory = [directory retain];
        [self buildWindow];
    }
    return self;
}

- (void)buildWindow
{
    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 560, 300) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                            backing:NSBackingStoreBuffered defer:NO];
    _window.releasedWhenClosed = NO;
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame:NSMakeRect(20, 50, 210, 230)] autorelease];
    sv.hasVerticalScroller = YES;
    sv.borderType = NSBezelBorder;
    _table = [[[NSTableView alloc] initWithFrame:sv.bounds] autorelease];
    NSTableColumn *col = [[[NSTableColumn alloc] initWithIdentifier:@"name"] autorelease];
    col.width = 190;
    [_table addTableColumn:col];
    _table.headerView = nil;
    _table.dataSource = self;
    _table.delegate = self;
    _table.target = self;
    _table.doubleAction = @selector(open:);
    sv.documentView = _table;
    [_window.contentView addSubview:sv];
    _preview = [[[NSImageView alloc] initWithFrame:NSMakeRect(250, 64, 290, 216)] autorelease];
    _preview.imageFrameStyle = NSImageFrameGrayBezel;
    [_window.contentView addSubview:_preview];
    NSButton *cancel = [NSButton buttonWithTitle:KPLocalized(@"Cancel", @"Cancel") target:self action:@selector(cancel:)];
    cancel.frame = NSMakeRect(370, 12, 80, 28);
    [_window.contentView addSubview:cancel];
    _openButton = [NSButton buttonWithTitle:KPLocalized(@"Open GarageBand", @"Open") target:self action:@selector(open:)];
    _openButton.frame = NSMakeRect(460, 12, 80, 28);
    _openButton.keyEquivalent = @"\r";
    _openButton.enabled = NO;
    [_window.contentView addSubview:_openButton];
    _window.title = _title ?: @"";     // windowDidLoad
    [_window center];
}

- (NSWindow *)window { return _window; }

- (NSArray *)fileNamesList
{
    if (!_names) {
        NSArray *n = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:[_directory path] error:nil];
        _names = [n retain];
    }
    return _names;
}

- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return [[self fileNamesList] count]; }
- (id)tableView:(NSTableView *)t objectValueForTableColumn:(NSTableColumn *)c row:(NSInteger)row { return [self fileNamesList][row]; }

- (void)tableViewSelectionDidChange:(NSNotification *)n
{
    [self previewRow:_table.selectedRow];
}

- (void)previewRow:(NSInteger)row
{
    if (row < 0 || row >= (NSInteger)[[self fileNamesList] count]) return;
    _openButton.enabled = YES;
    if (_preview.image) _preview.image = nil;
    NSURL *u = [_directory URLByAppendingPathComponent:[self fileNamesList][row]];
    _preview.image = [self imageFromTemplateFileAtURL:u];
}

- (void)selectRow:(NSInteger)row
{
    [_table selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
    [self previewRow:row];
}

- (NSImage *)imageFromTemplateFileAtURL:(NSURL *)url
{
    NSData *data = [NSData dataWithContentsOfURL:url];
    if (![data length]) return nil;
    MHKArchive *a = MHKArchiveOpenData([data bytes], [data length]);
    if (!a) return nil;
    NSImage *image = nil;
    size_t len = 0;
    const uint8_t *bmp = MHKArchiveResourceData(a, MHK_TYPE('t', 'B', 'M', 'P'), 2, &len);
    if (bmp) {
        uint8_t pal[768];
        size_t pl = 0;
        const uint8_t *pd = MHKArchiveResourceData(a, MHK_TYPE('t', 'P', 'A', 'L'), 2, &pl);
        if (pd) MHKPaletteExpand(pd, pl, pal);
        CGImageRef cg = MHKImageCreate(bmp, len, pd ? pal : NULL);
        if (cg) {
            image = [[[NSImage alloc] initWithSize:NSMakeSize(290, 216)] autorelease];
            [image lockFocus];
            CGContextDrawImage([[NSGraphicsContext currentContext] CGContext], CGRectMake(0, 0, 290, 216), cg);
            [image unlockFocus];
            CGImageRelease(cg);
        }
    }
    MHKArchiveClose(a);
    return image;
}

- (NSURL *)selectedFileURL { return _selected; }

- (NSDictionary *)outputOptions
{
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if (_selected) d[@"selectedFileURL"] = _selected;
    return d;
}

- (void)finishModal { if ([NSApp modalWindow] == _window) [NSApp stopModalWithCode:_selected ? 1 : 0]; [_window orderOut:nil]; }

- (void)open:(id)sender
{
    NSInteger row = _table.selectedRow;
    if (row >= 0 && row < (NSInteger)[[self fileNamesList] count]) {
        [_selected release];
        _selected = [[_directory URLByAppendingPathComponent:[self fileNamesList][row]] retain];
    }
    [self finishModal];
}

- (void)cancel:(id)sender
{
    [_selected release];
    _selected = nil;
    [self finishModal];
}

- (NSInteger)runModal { return KPRunWindowSheet(_window); }

- (void)dealloc { [_title release]; [_directory release]; [_selected release]; [_names release]; [_window release]; [super dealloc]; }

@end
