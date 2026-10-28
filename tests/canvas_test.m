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
        // Mosaic: a straight edge inside a block becomes a mix of the two colours.
        {
            [v clear];
            v.tool = KPToolBrush; v.brushSize = 30; v.color = [NSColor redColor];
            [v strokeFrom:NSMakePoint(40, 100) to:NSMakePoint(100, 100)];
            v.color = [NSColor blueColor];
            [v strokeFrom:NSMakePoint(101, 100) to:NSMakePoint(160, 100)];
            v.tool = KPToolMosaic; v.brushSize = 10;
            [v strokeFrom:NSMakePoint(100, 100) to:NSMakePoint(100, 100)];
            NSColor *mix = [v paintColorAtPoint:NSMakePoint(100, 100)];
            CHECK([mix alphaComponent] > 0.9);
            CHECK([mix redComponent] > 0.05 && [mix blueComponent] > 0.05 && [mix redComponent] < 0.95);
            NSColor *far = [v paintColorAtPoint:NSMakePoint(60, 100)];
            CHECK([far redComponent] > 0.95 && [far blueComponent] < 0.05);
        }
        // Smear: paint is dragged along the stroke into clear pixels.
        {
            [v clear];
            v.tool = KPToolBrush; v.brushSize = 10; v.color = [NSColor redColor];
            [v strokeFrom:NSMakePoint(100, 100) to:NSMakePoint(100, 100)];
            CHECK([[v paintColorAtPoint:NSMakePoint(120, 100)] alphaComponent] == 0);
            v.tool = KPToolSmear; v.brushSize = 6;
            [v strokeFrom:NSMakePoint(100, 100) to:NSMakePoint(112, 100)];
            [v strokeFrom:NSMakePoint(112, 100) to:NSMakePoint(120, 100)];
            NSColor *dragged = [v paintColorAtPoint:NSMakePoint(120, 100)];
            CHECK([dragged alphaComponent] > 0.7 && [dragged redComponent] > 0.9);
        }
        // Stamp: a 5x5 picture, white border and white middle pixel inside a red ring.
        {
            uint8_t px[5 * 5 * 4];
            for (int i = 0; i < 25; i++) { int x = i % 5, y = i / 5; BOOL ring = x >= 1 && x <= 3 && y >= 1 && y <= 3; BOOL mid = x == 2 && y == 2;
                uint8_t c[4] = {255, mid || !ring ? 255 : 0, mid || !ring ? 255 : 0, 255}; memcpy(px + i * 4, c, 4); }
            CGColorSpaceRef sp = CGColorSpaceCreateDeviceRGB();
            CGContextRef cx = CGBitmapContextCreate(px, 5, 5, 8, 20, sp, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
            CGImageRef img = CGBitmapContextCreateImage(cx);
            [v clear]; v.tool = KPToolStamp; v.brushSize = 10; // 30 bitmap px wide at scale 6 per source pixel
            [v setStampImage:img];
            [v strokeFrom:NSMakePoint(100, 100) to:NSMakePoint(100, 100)];
            CHECK([[v paintColorAtPoint:NSMakePoint(100, 100)] alphaComponent] > 0.9); // the white middle stays
            CHECK([[v paintColorAtPoint:NSMakePoint(100 - 4, 100)] alphaComponent] > 0.9 && [[v paintColorAtPoint:NSMakePoint(100 - 4, 100)] greenComponent] < 0.1); // red ring
            CHECK([[v paintColorAtPoint:NSMakePoint(100 - 8, 100)] alphaComponent] == 0); // the white border is transparent
            CGImageRelease(img); CGContextRelease(cx); CGColorSpaceRelease(sp);
        }
        printf(fails ? "%d failures\n" : "all passed\n", fails);
        return fails;
    }
}
