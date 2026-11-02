// KPAlert: over a window whose content can hold dialogs (the console's stage) it comes up inside that window; otherwise in a panel of its own.
#import "../src/App/KPAlert.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)

@interface StubStage : NSView
@property(nonatomic, assign) NSView *shown;
@property(nonatomic) int shows, dismisses;
@end
@implementation StubStage
@synthesize shown, shows, dismisses;
- (void)showDialog:(NSView *)v { shown = v; shows++; [self addSubview:v]; }
- (void)dismissDialog:(NSView *)v { if (v == shown) dismisses++; [v removeFromSuperview]; }
@end

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpalert: skipped (no KP3D_RESOURCES)"); return 0; }
        NSString *resources = [NSString stringWithUTF8String:res];
        NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1024, 768) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        w.releasedWhenClosed = NO;
        StubStage *stage = [[[StubStage alloc] initWithFrame:NSMakeRect(0, 0, 1024, 768)] autorelease];
        w.contentView = stage;
        [w orderFront:nil];
        __block BOOL inside = NO;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            inside = stage.shows == 1 && stage.shown.window == w && [NSApp modalWindow] == w;
            [NSApp stopModalWithCode:1];
        });
        NSInteger r = [KPAlert runWithMessage:@"Do you want to save\nyour picture?" information:nil buttons:@[@"Save", @"Don't Save", @"Cancel"] resources:resources overWindow:w];
        CHECK(r == 1, "the alert's answer comes back");
        CHECK(inside, "the alert is shown inside the window, modal on it");
        CHECK(stage.dismisses == 1 && !stage.shown.superview, "it is taken down after");
        __block BOOL ownPanel = NO;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            NSWindow *m = [NSApp modalWindow];
            ownPanel = m && m != w;
            [NSApp stopModalWithCode:2];
        });
        r = [KPAlert runWithMessage:@"No window" information:nil buttons:@[@"OK", @"Cancel"] resources:resources overWindow:nil];
        CHECK(r == 2 && ownPanel && stage.shows == 1, "without a window it runs in a panel of its own");
        [w close];
        [w release];
    }
    if (!fails) puts("kpalert: ok");
    return fails ? 1 : 0;
}
