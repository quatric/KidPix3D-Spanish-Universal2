#import "../src/MHK/MHK.h"
#import "../src/MHK/MHK3DA.h"
#import <Foundation/Foundation.h>
// Decodes every picture of every t3DA resource of the given libraries and checks its size:
// prints "library toons frames pictures bad".
int main(int argc, char **argv)
{
    int bad = 0;
    for (int i = 1; i < argc; i++) {
        MHKArchive *archive = MHKArchiveOpen(argv[i]);
        if (!archive)
            continue;
        uint16_t ids[512];
        uint32_t count = MHKArchiveResourceIDs(archive, MHK_TYPE('t', '3', 'D', 'A'), ids, 512);
        unsigned long frames = 0, pictures = 0, wrong = 0;
        for (uint32_t k = 0; k < count; k++) {
            size_t length;
            const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', '3', 'D', 'A'), ids[k], &length);
            MHK3DA *toon = MHK3DACreate(data, length);
            if (!toon) { wrong++; continue; }
            size_t w, h;
            MHK3DASize(toon, &w, &h);
            for (size_t f = 0; f < MHK3DAFrameCount(toon); f++)
                for (size_t p = 0; p < MHK3DAPictureCount(toon); p++) {
                    CGImageRef image = MHK3DACreateImage(toon, f, p);
                    if (!image || CGImageGetWidth(image) != w || CGImageGetHeight(image) != h)
                        wrong++;
                    else
                        pictures++;
                    CGImageRelease(image);
                }
            frames += MHK3DAFrameCount(toon);
            MHK3DAFree(toon);
        }
        printf("%s %u %lu %lu %lu\n", argv[i], count, frames, pictures, wrong);
        bad += wrong != 0;
        MHKArchiveClose(archive);
    }
    return bad != 0;
}
