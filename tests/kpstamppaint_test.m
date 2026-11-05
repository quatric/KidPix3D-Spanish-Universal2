// KPStampPaintView: painting whole pixels, turning, flipping, undo and restore on the stamp's 32 pixel bitmap.
#import "../src/App/KPStampPaintView.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
static unsigned Pixel(KPStampPaintView *v, int x, int y)
{
    CGImageRef img = [v copyImage];
    uint8_t px[4];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(px, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(cx, CGRectMake(-x, -(31 - y), 32, 32), img);
    CGContextRelease(cx); CGColorSpaceRelease(space); CGImageRelease(img);
    return px[0] << 16 | px[1] << 8 | px[2];
}
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        KPStampPaintView *v = [[KPStampPaintView alloc] initWithFrame:NSMakeRect(0, 0, 256, 256) stampImage:NULL];
        CGImageRef img = [v copyImage];
        CHECK(CGImageGetWidth(img) == 32 && CGImageGetHeight(img) == 32, "the stamp's own 32 x 32 pixels");
        CGImageRelease(img);
        CHECK(Pixel(v, 10, 20) == 0xffffff, "starts white");
        v.color = [NSColor colorWithDeviceRed:1 green:0 blue:0 alpha:1];
        v.tool = KPStampPaintPencil;
        [v paintFrom:NSMakePoint(5.7, 5.2) to:NSMakePoint(5.7, 5.2)];
        CHECK(Pixel(v, 5, 5) == 0xff0000 && Pixel(v, 6, 5) == 0xffffff && Pixel(v, 4, 5) == 0xffffff && Pixel(v, 5, 6) == 0xffffff, "the pencil paints that one whole pixel");
        [v paintFrom:NSMakePoint(0, 0) to:NSMakePoint(7, 3)];
        int line = 0;
        for (int x = 0; x < 8; x++) for (int y = 0; y < 4; y++) line += Pixel(v, x, y) == 0xff0000;
        CHECK(line == 8, "a pencil line is one pixel for each column it crosses");
        v.tool = KPStampPaintBrush;
        [v paintFrom:NSMakePoint(10, 20) to:NSMakePoint(10, 20)];
        CHECK(Pixel(v, 10, 20) == 0xff0000 && Pixel(v, 11, 21) == 0xff0000 && Pixel(v, 12, 20) == 0xffffff, "the brush paints a 3 x 3 square");
        [v rotate];
        CHECK(Pixel(v, 11, 10) == 0xff0000, "a quarter turn clockwise puts (10,20) at (11,10)");
        [v flip];
        CHECK(Pixel(v, 20, 10) == 0xff0000, "the flip mirrors it left to right");
        [v undo];
        CHECK(Pixel(v, 11, 10) == 0xff0000, "undo goes back one step");
        [v clear];
        CHECK(Pixel(v, 11, 10) == 0xffffff && Pixel(v, 0, 0) == 0xffffff, "the eraser wipes the whole stamp white");
        [v undo];
        CHECK(Pixel(v, 11, 10) == 0xff0000, "undo brings back what the eraser wiped");
        [v restoreOriginal];
        CHECK(Pixel(v, 11, 10) == 0xffffff && Pixel(v, 10, 20) == 0xffffff, "restore brings back the white original");
    }
    if (fails) return 1;
    puts("kpstamppaint: ok");
    return 0;
}
