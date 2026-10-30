// KPStampPaintView: painting, turning, flipping, undo and restore on its 128 pixel bitmap.
#import "../src/App/KPStampPaintView.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
static unsigned Pixel(KPStampPaintView *v, int x, int y)
{
    CGImageRef img = [v copyImage];
    uint8_t px[4];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(px, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(cx, CGRectMake(-x, -(127 - y), 128, 128), img);
    CGContextRelease(cx); CGColorSpaceRelease(space); CGImageRelease(img);
    return px[0] << 16 | px[1] << 8 | px[2];
}
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        KPStampPaintView *v = [[KPStampPaintView alloc] initWithFrame:NSMakeRect(0, 0, 256, 256) stampImage:NULL];
        CHECK(Pixel(v, 10, 20) == 0xffffff, "starts white");
        v.color = [NSColor colorWithDeviceRed:1 green:0 blue:0 alpha:1];
        v.tool = KPStampPaintBrush;
        [v paintFrom:NSMakePoint(10, 20) to:NSMakePoint(10, 20.5)];
        CHECK(Pixel(v, 10, 20) == 0xff0000, "the brush paints red where it goes");
        [v rotate];
        CHECK(Pixel(v, 107, 10) == 0xff0000, "a quarter turn clockwise puts (10,20) at (107,10)");
        [v flip];
        CHECK(Pixel(v, 20, 10) == 0xff0000, "the flip mirrors it left to right");
        [v undo];
        CHECK(Pixel(v, 107, 10) == 0xff0000, "undo goes back one step");
        v.tool = KPStampPaintEraser;
        [v paintFrom:NSMakePoint(107, 10) to:NSMakePoint(107, 10.5)];
        CHECK(Pixel(v, 107, 10) == 0xffffff, "the eraser paints white");
        [v restoreOriginal];
        CHECK(Pixel(v, 107, 10) == 0xffffff && Pixel(v, 10, 20) == 0xffffff, "restore brings back the white original");
    }
    if (fails) return 1;
    puts("kpstamppaint: ok");
    return 0;
}
