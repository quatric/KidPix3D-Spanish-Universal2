// KPColorPicker: the BigPicker.MHK hexagons are swatches; the corners between them are not.
#import "../src/App/KPColorPicker.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpcolorpicker: skipped (no KP3D_RESOURCES)"); return 0; }
        KPColorPicker *p = [KPColorPicker pickerWithResourcesPath:[NSString stringWithUTF8String:res]];
        CHECK(p != nil, "the picker loads");
        CHECK(NSEqualSizes(p.frame.size, NSMakeSize(304, 292)), "152 x 146 at twice the size");
        CHECK([p colorAtPoint:NSMakePoint(1, 1)] == nil, "the corner is no swatch");
        int hits = 0; double lastR = -1; int distinct = 0;
        for (int y = 0; y < 292; y += 2) for (int x = 0; x < 304; x += 2) {
            NSColor *c = [p colorAtPoint:NSMakePoint(x, y)];
            if (c) { hits++; if (fabs(c.redComponent - lastR) > 0.05) { distinct++; lastR = c.redComponent; } }
        }
        CHECK(hits > 3000 && distinct > 20, "many swatches in many colours");
        __block NSColor *picked = nil;
        p.pickHandler = ^(NSColor *c) { picked = [c retain]; };
        for (int y = 0; y < 292 && !picked; y += 2) for (int x = 0; x < 304 && !picked; x += 2) if ([p colorAtPoint:NSMakePoint(x, y)]) {
            NSEvent *e = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(x, y) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:1];
            [p mouseDown:e];
        }
        CHECK(picked != nil, "pressing a swatch picks its colour");
        CHECK([KPColorPicker pickerWithResourcesPath:@"/nonexistent"] == nil, "no archive, no picker");
    }
    puts(fails ? "kpcolorpicker FAILED" : "kpcolorpicker: all passed");
    return fails != 0;
}
