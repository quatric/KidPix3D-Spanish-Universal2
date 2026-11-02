#import "KPSlideShowControls.h"

@implementation KPSlideShowControls {
    NSPanel *_panel;
    NSButton *_previous, *_stop, *_next;
    void (^_handler)(int);
}
@synthesize panel = _panel;

- (instancetype)init
{
    if ((self = [super init])) {
        _panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 150, 40)
                                            styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                              backing:NSBackingStoreBuffered defer:NO];
        _panel.level = NSScreenSaverWindowLevel;
        _panel.opaque = NO;
        _panel.backgroundColor = [NSColor colorWithWhite:0 alpha:0.6];
        _panel.releasedWhenClosed = NO;
        _previous = [self buttonTitled:@"◀" frame:NSMakeRect(10, 6, 40, 28) action:@selector(previousPushed:)];
        _stop = [self buttonTitled:@"■" frame:NSMakeRect(55, 6, 40, 28) action:@selector(stopPushed:)];
        _next = [self buttonTitled:@"▶" frame:NSMakeRect(100, 6, 40, 28) action:@selector(nextPushed:)];
    }
    return self;
}

- (NSButton *)buttonTitled:(NSString *)t frame:(NSRect)f action:(SEL)a
{
    NSButton *b = [NSButton buttonWithTitle:t target:self action:a];
    b.frame = f;
    [_panel.contentView addSubview:b];
    return b;
}

- (void)setEventsHandler:(void (^)(int))handler
{
    [_handler release];
    _handler = [handler copy];
}

- (void)send:(int)e { if (_handler) _handler(e); }
- (void)previousPushed:(id)sender { [self send:KPSlideControlPrevious]; }
- (void)nextPushed:(id)sender { [self send:KPSlideControlNext]; }

// Stop reports, then disables itself so it can't fire twice.
- (void)stopPushed:(id)sender { [self send:KPSlideControlStop]; _stop.enabled = NO; }

- (void)setControl:(int)control enabled:(BOOL)enabled
{
    if (control == 1) _previous.enabled = enabled;
    else if (control == 3) _next.enabled = enabled;
}

- (void)setCanvasRect:(NSRect)r
{
    NSRect f = _panel.frame;
    f.origin = NSMakePoint(NSMidX(r) - f.size.width / 2, NSMinY(r) + 20);
    [_panel setFrame:f display:NO];
}

- (NSView *)detachBar
{
    NSView *bar = [[_panel.contentView retain] autorelease];
    _panel.contentView = [[[NSView alloc] initWithFrame:bar.frame] autorelease];
    bar.wantsLayer = YES;      // the panel's dark see-through background goes with it
    bar.layer.backgroundColor = [[NSColor colorWithWhite:0 alpha:0.6] CGColor];
    bar.layer.cornerRadius = 6;
    return bar;
}

- (void)dealloc { [_panel release]; [_handler release]; [super dealloc]; }

@end
