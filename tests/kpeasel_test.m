#import <Cocoa/Cocoa.h>
#import "../src/App/KPEaselView.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpeasel: skipped (no KP3D_RESOURCES)"); return 0; }
        setenv("KP3D_NOSOUND", "1", 1);
        KPEaselView *v = [KPEaselView easelViewWithResourcesPath:[NSString stringWithUTF8String:res]];
        CHECK(v != nil, "easel archive opens");
        CHECK(v.buttonCount >= 24, "the buttons of MBTN 75 load");
        NSRect d = v.drawingRect;
        CHECK(d.size.width > 700 && d.size.width < 740 && d.size.height > 530 && d.size.height < 560, "drawing area is about 720 x 542");
        CHECK(NSEqualRects([v rectForMessage:224], NSMakeRect(25, 0, 109, 78)) , "Backgrounds oval where the script puts it");
        __block int got = 0;
        v.messageHandler = ^(int m) { got = m; };
        [v pressMessage:222];
        CHECK(got == 222, "a press reaches the handler");
        // drawing renders without trouble
        NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
        [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
        NSColor *c = [rep colorAtX:500 y:300];
        CHECK([c redComponent] > 0.95 && [c greenComponent] > 0.95 && [c blueComponent] > 0.95, "the drawing area is white");
        NSColor *edge = [rep colorAtX:500 y:40];
        CHECK([edge alphaComponent] > 0.9, "the console art covers the window");
    }
    puts(fails ? "kpeasel FAILED" : "kpeasel: all passed");
    return fails != 0;
}
