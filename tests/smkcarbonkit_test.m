#import "../src/SMKCarbonKit/SMKCarbonKit.h"
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <CoreServices/CoreServices.h>

static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

static void WritePNG(NSString *path, BOOL withAlpha)
{
    // One pixel: half transparent red (or opaque red).
    uint8_t px[4] = {withAlpha ? 128 : 255, 0, 0, withAlpha ? 128 : 255};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(px, 1, 1, 8, 4, space, withAlpha ? kCGImageAlphaPremultipliedLast : kCGImageAlphaNoneSkipLast);
    CGImageRef image = CGBitmapContextCreateImage(ctx);
    CGImageDestinationRef dest = CGImageDestinationCreateWithURL((CFURLRef)[NSURL fileURLWithPath:path], kUTTypePNG, 1, NULL);
    CGImageDestinationAddImage(dest, image, NULL);
    CGImageDestinationFinalize(dest);
    CFRelease(dest); CGImageRelease(image); CGContextRelease(ctx); CGColorSpaceRelease(space);
}

int main(void)
{
    @autoreleasepool {
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"smkcarbonkit_test"];
        [[NSFileManager defaultManager] removeItemAtPath:dir error:NULL];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
        NSString *alpha = [dir stringByAppendingPathComponent:@"a.png"], *opaque = [dir stringByAppendingPathComponent:@"b.png"];
        WritePNG(alpha, YES);
        WritePNG(opaque, NO);
        [@"x" writeToFile:[dir stringByAppendingPathComponent:@"c.txt"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];

        CGImageRef premul = SMKCGImageCreatePremultipliedWithPath((CFStringRef)alpha);
        CHECK(premul && CGImageGetAlphaInfo(premul) == kCGImageAlphaPremultipliedFirst);
        CFDataRef data = CGDataProviderCopyData(CGImageGetDataProvider(premul));
        const uint8_t *p = CFDataGetBytePtr(data); // A R G B
        CHECK(p[0] == 128 && p[1] == 128 && p[2] == 0 && p[3] == 0);
        CFRelease(data);

        CGImageRef straight = SMKCGImageCreateWithURL((CFURLRef)[NSURL fileURLWithPath:alpha]);
        CHECK(straight && CGImageGetAlphaInfo(straight) == kCGImageAlphaFirst);
        data = CGDataProviderCopyData(CGImageGetDataProvider(straight));
        p = CFDataGetBytePtr(data);
        CHECK(p[0] == 128 && p[1] == 255 && p[2] == 0);
        CFRelease(data);

        CGImageRef none = SMKCGImageCreateNoAlphaWithPath((CFStringRef)alpha);
        CHECK(none && CGImageGetAlphaInfo(none) == kCGImageAlphaNoneSkipFirst);
        // An opaque file is always loaded without alpha.
        CGImageRef forced = SMKCGImageCreatePremultipliedWithPath((CFStringRef)opaque);
        CHECK(forced && CGImageGetAlphaInfo(forced) == kCGImageAlphaNoneSkipFirst);
        CHECK(SMKCGImageCreateWithPath((CFStringRef)[dir stringByAppendingPathComponent:@"c.txt"]) == NULL);
        CHECK(SMKCGImageCreateWithPath((CFStringRef)@"/nonexistent.png") == NULL);

        CFMutableArrayRef all = SMKCopyImagesWithExtensionAtURL(CFSTR("png"), (CFURLRef)[NSURL fileURLWithPath:dir]);
        CHECK(CFArrayGetCount(all) == 2);
        CFRelease(all);
        CGImageRelease(premul); CGImageRelease(straight); CGImageRelease(none); CGImageRelease(forced);
        [[NSFileManager defaultManager] removeItemAtPath:dir error:NULL];
        printf(fails ? "%d failures\n" : "all passed\n", fails);
    }
    return fails != 0;
}
