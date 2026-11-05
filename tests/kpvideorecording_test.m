// Non-camera parts of the video recording window: the 3-2-1 count-down, time labels, the device list and the window's controls.
#import "../src/App/KPPaths.h"
#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>
#import "../src/App/KPVideoRecording.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { fails++; printf("FAIL: " __VA_ARGS__); printf("\n"); } } while (0)

@interface Probe : NSObject <KPCountDownDelegate> { @public int will, did; }
@end
@implementation Probe
- (void)countDownWillEnd:(KPCountDown *)c { will++; }
- (void)countDownDidEnd:(KPCountDown *)c { did++; }
@end

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        CHECK([KPVideoTimeString(0) isEqualToString:@"0:00"], "time 0");
        CHECK([KPVideoTimeString(59.6) isEqualToString:@"1:00"], "time 59.6");
        CHECK([KPVideoTimeString(125) isEqualToString:@"2:05"], "time 125");
        CHECK([KPVideoTimeString(-3) isEqualToString:@"0:00"], "negative time");

        // three numbers light up, then the fourth tick ends the count-down: willEnd before didEnd, the view removed
        NSView *host = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 240)];
        Probe *p = [[Probe alloc] init];
        KPCountDown *cd = [[KPCountDown alloc] init];
        cd.delegate = p;
        [cd runInView:host];
        CHECK(cd.view.superview == host, "count-down view added to the host");
        CHECK([cd currentNumber] == 3, "starts at 3");
        [cd tick]; CHECK([cd currentNumber] == 2 && !p->did, "after tick 1");
        [cd tick]; CHECK([cd currentNumber] == 1 && !p->did, "after tick 2");
        [cd tick]; CHECK([cd currentNumber] == 0 && !p->did, "after tick 3 (1 shown, waiting)");
        [cd tick];
        CHECK(p->will == 1 && p->did == 1, "ended once (%d %d)", p->will, p->did);
        CHECK(cd.view.superview == nil, "view removed at the end");

        // device list: one menu item per connected device, or a disabled None
        for (NSString *type in @[AVMediaTypeVideo, AVMediaTypeAudio]) {
            KPCaptureDeviceList *l = [KPCaptureDeviceList captureDeviceListForMediaType:type];
            CHECK(l == [KPCaptureDeviceList captureDeviceListForMediaType:type], "one list per media type");
            NSMenu *m = [[NSMenu alloc] init];
            [l attachMenu:m];
            NSUInteger n = [[l devices] count];
            CHECK([m numberOfItems] == (NSInteger)(n ? n : 1), "%s menu items %ld for %lu devices", [type UTF8String], (long)[m numberOfItems], (unsigned long)n);
            if (n) CHECK([l deviceForMenuItem:[m itemAtIndex:0]] == [l devices][0], "item 0 is device 0");
            else CHECK(![[m itemAtIndex:0] isEnabled] && [l defaultDevice] == nil, "None when no devices");
        }

        // the window: record enabled only with a running camera; play/import start disabled
        KPVideoRecordingController *c = [[KPVideoRecordingController alloc] initWithImportHandler:^(NSURL *u, BOOL g) {}];
        NSWindow *w = [c window];
        NSMutableArray *titles = [NSMutableArray array];
        for (NSView *v in [w.contentView subviews]) if ([v isKindOfClass:[NSButton class]]) [titles addObject:[(NSButton *)v title]];
        // the buttons read as the edition's Localizable.strings has them (Grabar, Presentar, Importar in the Spanish Edition)
        NSString *record = KPLocalized(@"HintStrings.169", @"Record"), *play = KPLocalized(@"HintStrings.171", @"Play"), *import = KPLocalized(@"Import", @"Import");
        for (NSString *t in @[record, play, import, @"Cancel", @"Costume frame guideline"])
            CHECK([titles containsObject:t], "button %s", [t UTF8String]);
        for (NSView *v in [w.contentView subviews])
            if ([v isKindOfClass:[NSButton class]] && ([[(NSButton *)v title] isEqual:play] || [[(NSButton *)v title] isEqual:import]))
                CHECK(![(NSButton *)v isEnabled], "%s starts disabled", [[(NSButton *)v title] UTF8String]);
    }
    printf(fails ? "kpvideorecording: %d FAILED\n" : "kpvideorecording: all passed\n", fails);
    return fails != 0;
}
