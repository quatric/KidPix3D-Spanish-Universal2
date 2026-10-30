// KPSplash: Splash.MHK's card plays its 72 frames and closes at the end.
#import "../src/App/KPSplash.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpsplash: skipped (no KP3D_RESOURCES)"); return 0; }
        setenv("KP3D_NOSOUND", "1", 1);
        KPSplash *s = [KPSplash splashWithResourcesPath:[NSString stringWithUTF8String:res]];
        CHECK(s != nil, "the card loads");
        CHECK(s.frameCount == 72, "72 frames");
        CHECK(NSEqualSizes(s.window.contentView.frame.size, NSMakeSize(1024, 768)), "1024 x 768");
        __block int closed = 0;
        s.completion = ^{ closed++; };
        [s show];
        for (int i = 0; i < 71; i++) [s stepFrame];
        CHECK(s.currentFrame == 71 && closed == 0, "the last frame is shown");
        [s stepFrame];
        CHECK(closed == 1, "it closes after the last frame");
        [s close];
        CHECK(closed == 1, "closing twice calls back once");
        CHECK([KPSplash splashWithResourcesPath:@"/nonexistent"] == nil, "no archive, no card");
    }
    puts(fails ? "kpsplash FAILED" : "kpsplash: all passed");
    return fails != 0;
}
