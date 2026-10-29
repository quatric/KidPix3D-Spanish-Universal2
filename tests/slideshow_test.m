#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include "../src/App/KPSlideShow.h"
#include "../src/QuickDraw/QDMovie.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

static CGImageRef Solid(size_t w, size_t h, double r, double g, double b)
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(NULL, w, h, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextSetRGBFillColor(cx, r, g, b, 1);
    CGContextFillRect(cx, CGRectMake(0, 0, w, h));
    CGImageRef image = CGBitmapContextCreateImage(cx);
    CGContextRelease(cx);
    return image;
}

static void Pixel(CGImageRef image, size_t x, size_t y, uint8_t out[4])
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(out, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(cx, CGRectMake(-(double)x, -((double)CGImageGetHeight(image) - 1 - (double)y), (double)CGImageGetWidth(image), (double)CGImageGetHeight(image)), image);
    CGContextRelease(cx);
}

int main(void)
{
    @autoreleasepool {
        NSString *dir = NSTemporaryDirectory();
        KPSlideShow *show = [[[KPSlideShow alloc] init] autorelease];
        CGImageRef red = Solid(64, 48, 1, 0, 0), green = Solid(64, 48, 0, 1, 0), blue = Solid(32, 48, 0, 0, 1);
        CHECK(show.count == 0 && ![show addPage:NULL seconds:1] && ![show saveToPath:[dir stringByAppendingPathComponent:@"empty.ksd"]] && ![show exportMovieToPath:[dir stringByAppendingPathComponent:@"e.mov"] reduced:NO]);
        CHECK([show addPage:red seconds:1] && [show addPage:green seconds:2] && [show addPage:blue seconds:0.1]);
        CHECK(show.count == 3 && [show secondsAtIndex:2] == 0.5 && [show secondsAtIndex:1] == 2 && fabs(show.totalSeconds - 3.5) < 1e-9);      // clamped to 0.5
        CHECK([show setSeconds:500 atIndex:2] && [show secondsAtIndex:2] == 60 && [show setSeconds:1 atIndex:2] && ![show setSeconds:1 atIndex:3]);
        CHECK([show movePageFromIndex:2 toIndex:0] && [show pageAtIndex:0] == blue && [show pageAtIndex:2] == green && ![show movePageFromIndex:5 toIndex:0]);
        CHECK([show insertPage:red seconds:1 atIndex:1] && show.count == 4 && ![show insertPage:red seconds:1 atIndex:9]);
        CHECK([show removePageAtIndex:1] && show.count == 3 && ![show removePageAtIndex:3] && [show pageAtIndex:9] == NULL && [show secondsAtIndex:9] == 0);
        // saved and opened: the pages' pixels and times
        NSString *file = [dir stringByAppendingPathComponent:@"show_test.ksd"];
        CHECK([show saveToPath:file]);
        KPSlideShow *back = [KPSlideShow slideShowAtPath:file];
        CHECK(back && back.count == 3 && fabs([back secondsAtIndex:0] - 1) < 0.001 && fabs([back secondsAtIndex:2] - 2) < 0.001);
        uint8_t px[4];
        Pixel([back pageAtIndex:0], 5, 5, px);
        CHECK(px[2] > 240 && px[0] < 20);                      // the first page is blue
        Pixel([back pageAtIndex:1], 5, 5, px);
        CHECK(px[0] > 240 && px[2] < 20);                      // then red
        CHECK([KPSlideShow slideShowAtPath:@"/nonexistent/x.ksd"] == nil && [KPSlideShow slideShowAtPath:nil] == nil);
        NSString *junk = [dir stringByAppendingPathComponent:@"show_junk.ksd"];
        [@"nope" writeToFile:junk atomically:YES encoding:NSUTF8StringEncoding error:nil];
        CHECK([KPSlideShow slideShowAtPath:junk] == nil);
        // the movie: 1 + 1 + 2 seconds = 4 seconds, 64 x 48 (the narrow blue page centred on white), halved when reduced
        NSString *movie = [dir stringByAppendingPathComponent:@"show_test.mov"];
        CHECK([show exportMovieToPath:movie reduced:NO]);
        QDMovie *m = QDMovieOpenFile([movie fileSystemRepresentation]);
        QDRect nb;
        CHECK(m && abs(QDMovieGetDuration(m) - 2400) <= 60 && QDMovieGetNaturalBounds(m, &nb) == QDMovieNoErr && nb.right - nb.left == 32 && nb.bottom - nb.top == 48);
        if (m) QDMovieDispose(m);
        CHECK([show exportMovieToPath:movie reduced:YES]);
        m = QDMovieOpenFile([movie fileSystemRepresentation]);
        CHECK(m && QDMovieGetNaturalBounds(m, &nb) == QDMovieNoErr && nb.right - nb.left == 16 && nb.bottom - nb.top == 24);
        if (m) QDMovieDispose(m);
        CHECK(![show exportMovieToPath:@"/nonexistent/x/y.mov" reduced:NO] && ![show exportMovieToPath:nil reduced:NO]);
        for (NSString *f in @[file, junk, movie]) [[NSFileManager defaultManager] removeItemAtPath:f error:nil];
        CGImageRelease(red); CGImageRelease(green); CGImageRelease(blue);
    }
    if (fails) { printf("%d failures\n", fails); return 1; }
    printf("all passed\n");
    return 0;
}
