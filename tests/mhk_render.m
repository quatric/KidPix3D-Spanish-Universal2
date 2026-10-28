#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import "../src/MHK/MHKPlayer.h"
#import "../src/MHK/MHKImage.h"
// mhk_render archive scriptID frame out.png
int main(int argc, char **argv)
{
    @autoreleasepool {
        MHKArchive *a = MHKArchiveOpen(argv[1]);
        MHKPlayer *p = a ? MHKPlayerCreate(a, (uint16_t)atoi(argv[2])) : NULL;
        if (!p) { printf("no player\n"); return 1; }
        CGSize s = MHKPlayerSize(p);
        printf("size %.0fx%.0f frames %u tempo %u\n", s.width, s.height, MHKPlayerFrameCount(p), MHKPlayerTempo(p));
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef ctx = CGBitmapContextCreate(NULL, (size_t)s.width, (size_t)s.height, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGContextSetRGBFillColor(ctx, 0.85, 0.85, 0.85, 1);
        CGContextFillRect(ctx, CGRectMake(0, 0, s.width, s.height));
        if (argc > 5) { // composite over the picture with the same id as the script
            size_t len; const uint8_t *d = MHKArchiveResourceData(a, MHK_TYPE('t','B','M','P'), (uint16_t)atoi(argv[2]), &len);
            CGImageRef bg = d ? MHKImageCreate(d, len, NULL) : NULL;
            if (bg) CGContextDrawImage(ctx, CGRectMake(0, s.height - CGImageGetHeight(bg), CGImageGetWidth(bg), CGImageGetHeight(bg)), bg);
        }
        MHKPlayerDrawFrame(p, (uint32_t)atoi(argv[3]), ctx);
        CGImageRef img = CGBitmapContextCreateImage(ctx);
        NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[4]]];
        CGImageDestinationRef d = CGImageDestinationCreateWithURL((CFURLRef)url, CFSTR("public.png"), 1, NULL);
        CGImageDestinationAddImage(d, img, NULL); CGImageDestinationFinalize(d);
        return 0;
    }
}
