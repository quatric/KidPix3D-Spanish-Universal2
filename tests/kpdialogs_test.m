// The original's dialogs of en.lproj/Data/*.MHK come up as views of their own picture's size with their buttons.
#import "../src/App/KPEaselView.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpdialogs: skipped (no KP3D_RESOURCES)"); return 0; }
        NSString *root = [NSString stringWithUTF8String:res];
        setenv("KP3D_NOSOUND", "1", 1);
        NSArray *names = @[@"EnterName", @"EnterSnd", @"SlideShow", @"TimerSettings", @"TransSound", @"RDlgLogin", @"RFlattenDlg", @"RPickBgColorDlg", @"RPronounceDlg", @"RABCTextDlg", @"StampEd", @"PickerUndo"];
        for (NSString *n in names) {
            KPEaselView *v = [KPEaselView dialogViewWithResourcesPath:root name:n];
            char m[100]; snprintf(m, sizeof m, "%s loads", [n UTF8String]);
            CHECK(v != nil && v.frame.size.width > 50 && v.frame.size.height > 50, m);
            if (v) printf("%s %.0fx%.0f buttons %lu\n", [n UTF8String], v.frame.size.width, v.frame.size.height, (unsigned long)v.buttonCount);
            if (v && getenv("KP3D_DIALOG_PNG")) {
                NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
                [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
                [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[NSString stringWithFormat:@"%s/dialog_%@.png", getenv("KP3D_DIALOG_PNG"), n] atomically:YES];
            }
        }
        KPEaselView *e = [KPEaselView dialogViewWithResourcesPath:root name:@"EnterName"];
        CHECK([e rectForMessage:1395].size.width == 83 && [e rectForMessage:1395].origin.x == 291 - 193, "OK sits at its place inside the dialog");
        __block int got = 0;
        e.messageHandler = ^(int msg) { got = msg; };
        [e pressMessage:1396];
        CHECK(got == 1396, "a press sends the message");
        CHECK([KPEaselView dialogViewWithResourcesPath:root name:@"NoSuchDialog"] == nil, "no archive, no dialog");
    }
    puts(fails ? "kpdialogs FAILED" : "kpdialogs: all passed");
    return fails != 0;
}
