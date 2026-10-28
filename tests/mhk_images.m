#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <CoreServices/CoreServices.h>
#import "../src/MHK/MHK.h"
#import "../src/MHK/MHKImage.h"
// Decodes every tBMP and tTHM in the archives given and prints counts and a
// checksum of the RGBA pixels; with --png <dir> it also saves the first image of each archive.
int main(int argc, char **argv)
{
    @autoreleasepool {
        const char *pngDir = NULL;
        int first = 1;
        if (argc > 2 && !strcmp(argv[1], "--png")) { pngDir = argv[2]; first = 3; }
        unsigned long ok = 0, fail = 0, total = 0; uint64_t sum = 1469598103934665603ULL;
        for (int i = first; i < argc; i++) {
            MHKArchive *a = MHKArchiveOpen(argv[i]);
            if (!a) continue;
            BOOL saved = NO;
            const uint32_t tags[2] = {MHK_TYPE('t','B','M','P'), MHK_TYPE('t','T','H','M')};
            for (int t = 0; t < 2; t++) {
                uint16_t ids[8192];
                uint32_t n = MHKArchiveResourceIDs(a, tags[t], ids, 8192);
                for (uint32_t k = 0; k < n && k < 8192; k++) {
                    size_t len;
                    const uint8_t *d = MHKArchiveResourceData(a, tags[t], ids[k], &len);
                    if (!d) continue;
                    total++;
                    CGImageRef img = MHKImageCreate(d, len, NULL);
                    if (!img) { fail++; continue; }
                    ok++;
                    CFDataRef pix = CGDataProviderCopyData(CGImageGetDataProvider(img));
                    const uint8_t *p = CFDataGetBytePtr(pix);
                    for (CFIndex j = 0; j < CFDataGetLength(pix); j++) sum = (sum ^ p[j]) * 1099511628211ULL;
                    CFRelease(pix);
                    if (pngDir && !saved && CGImageGetWidth(img) > 100) {
                        NSString *name = [[[NSString stringWithUTF8String:argv[i]] lastPathComponent] stringByDeletingPathExtension];
                        NSURL *url = [NSURL fileURLWithPath:[NSString stringWithFormat:@"%s/%@.png", pngDir, name]];
                        CGImageDestinationRef dest = CGImageDestinationCreateWithURL((CFURLRef)url, CFSTR("public.png"), 1, NULL);
                        CGImageDestinationAddImage(dest, img, NULL); CGImageDestinationFinalize(dest); CFRelease(dest);
                        saved = YES;
                    }
                    CGImageRelease(img);
                }
            }
            MHKArchiveClose(a);
        }
        printf("total %lu decoded %lu failed %lu checksum %016llx\n", total, ok, fail, sum);
        return 0;
    }
}
