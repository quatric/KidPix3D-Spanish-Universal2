#import "../src/MHK/MHK.h"
#import "../src/MHK/MHKSWF.h"
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
// Renders the first and last frame of every tSWF of the given libraries and checks that something is
// drawn: prints "library swfs frames blank failed". With KP3D_SHEET=path.png the first frames of the
// first SWFs are written as a contact sheet.
int main(int argc, char **argv)
{
    int bad = 0;
    const char *sheetPath = getenv("KP3D_SHEET");
    size_t cell = 120, perRow = 8, shown = 0, sheetMax = 48;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef sheet = sheetPath ? CGBitmapContextCreate(NULL, cell * perRow, cell * (sheetMax / perRow), 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast) : NULL;
    if (sheet) { CGContextSetRGBFillColor(sheet, 0.85, 0.85, 0.85, 1); CGContextFillRect(sheet, CGRectMake(0, 0, cell * perRow, cell * (sheetMax / perRow))); }
    for (int i = 1; i < argc; i++) {
        MHKArchive *archive = MHKArchiveOpen(argv[i]);
        if (!archive)
            continue;
        uint16_t ids[1024];
        uint32_t count = MHKArchiveResourceIDs(archive, MHK_TYPE('t', 'S', 'W', 'F'), ids, 1024);
        unsigned long frames = 0, blank = 0, failed = 0;
        for (uint32_t k = 0; k < count; k++) {
            size_t length;
            const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'S', 'W', 'F'), ids[k], &length);
            MHKSWF *swf = data ? MHKSWFCreate(data, length) : NULL;
            if (!swf) { failed++; continue; }
            double w, h;
            MHKSWFSize(swf, &w, &h);
            size_t pw = (size_t)ceil(w), ph = (size_t)ceil(h);
            if (!pw || !ph || pw > 6000 || ph > 6000) { failed++; MHKSWFFree(swf); continue; }
            frames += MHKSWFFrameCount(swf);
            size_t picks[2] = {0, MHKSWFFrameCount(swf) - 1};
            for (int t = 0; t < 2; t++) {
                CGContextRef ctx = CGBitmapContextCreate(NULL, pw, ph, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
                MHKSWFDrawFrame(swf, picks[t], ctx, 1.0);
                const uint8_t *px = CGBitmapContextGetData(ctx);
                size_t inked = 0, rb = CGBitmapContextGetBytesPerRow(ctx);
                for (size_t y = 0; y < ph; y++)
                    for (size_t x = 0; x < pw; x++)
                        if (px[y * rb + x * 4 + 3]) inked++;
                if (!inked) blank++;
                if (t == 0 && sheet && shown < sheetMax) {
                    CGImageRef image = CGBitmapContextCreateImage(ctx);
                    double sc = MIN((cell - 4.0) / pw, (cell - 4.0) / ph);
                    CGRect r = CGRectMake((shown % perRow) * cell + 2, (sheetMax / perRow - 1 - shown / perRow) * cell + 2, pw * sc, ph * sc);
                    CGContextDrawImage(sheet, r, image);
                    CGImageRelease(image);
                    shown++;
                }
                CGContextRelease(ctx);
            }
            MHKSWFFree(swf);
        }
        printf("%s %u %lu %lu %lu\n", argv[i], count, frames, blank, failed);
        bad += failed != 0 || blank != 0;
        MHKArchiveClose(archive);
    }
    if (sheet) {
        CGImageRef image = CGBitmapContextCreateImage(sheet);
        CGImageDestinationRef dest = CGImageDestinationCreateWithURL((CFURLRef)[NSURL fileURLWithPath:[NSString stringWithUTF8String:sheetPath]], CFSTR("public.png"), 1, NULL);
        CGImageDestinationAddImage(dest, image, NULL);
        CGImageDestinationFinalize(dest);
    }
    return bad != 0;
}
