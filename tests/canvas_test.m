#import "../src/App/KPCanvasView.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        int fails = 0;
        [NSApplication sharedApplication];
        KPCanvasView *v = [[KPCanvasView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200) size:NSMakeSize(600, 400)];
        CHECK([[v paintColorAtPoint:NSMakePoint(50, 50)] alphaComponent] == 0);
        v.tool = KPToolBrush; v.color = [NSColor blueColor]; v.brushSize = 10;
        [v strokeFrom:NSMakePoint(10, 100) to:NSMakePoint(200, 100)];
        NSColor *c = [v paintColorAtPoint:NSMakePoint(100, 100)];
        CHECK([c alphaComponent] > 0.8 && [c blueComponent] > 0.9 && [c redComponent] < 0.1);
        CHECK([[v paintColorAtPoint:NSMakePoint(100, 150)] alphaComponent] == 0);
        v.tool = KPToolEraser;
        [v strokeFrom:NSMakePoint(90, 100) to:NSMakePoint(110, 100)];
        CHECK([[v paintColorAtPoint:NSMakePoint(100, 100)] alphaComponent] == 0);
        CHECK([[v paintColorAtPoint:NSMakePoint(150, 100)] alphaComponent] > 0.8);
        // An effect brush changes painted colours: blue becomes grey with the same value.
        v.tool = KPToolBrush; v.color = [NSColor colorWithDeviceRed:0.2 green:0.4 blue:0.8 alpha:1];
        [v strokeFrom:NSMakePoint(10, 40) to:NSMakePoint(200, 40)];
        v.tool = KPToolGreyscale; v.brushSize = 8;
        [v strokeFrom:NSMakePoint(90, 40) to:NSMakePoint(110, 40)];
        NSColor *grey = [v paintColorAtPoint:NSMakePoint(100, 40)];
        CHECK(fabs([grey redComponent] - [grey blueComponent]) < 0.02 && [grey redComponent] > 0.7);
        NSColor *untouched = [v paintColorAtPoint:NSMakePoint(180, 40)];
        CHECK([untouched blueComponent] > [untouched redComponent] + 0.3);
        // Emboss on a flat colour gives mid grey (value + 127 - value).
        [v clear];
        v.tool = KPToolBrush; v.color = [NSColor colorWithDeviceRed:0.4 green:0.4 blue:0.4 alpha:1]; v.brushSize = 20;
        [v strokeFrom:NSMakePoint(20, 60) to:NSMakePoint(280, 60)];
        v.tool = KPToolEmboss; v.brushSize = 6;
        [v strokeFrom:NSMakePoint(140, 60) to:NSMakePoint(160, 60)];
        NSColor *embossed = [v paintColorAtPoint:NSMakePoint(150, 60)];
        CHECK(fabs([embossed redComponent] - 127.0 / 255) < 0.03);
        [v clear];
        CHECK([[v paintColorAtPoint:NSMakePoint(150, 100)] alphaComponent] == 0);
        printf(fails ? "%d failures\n" : "all passed\n", fails);
        return fails;
    }
}
