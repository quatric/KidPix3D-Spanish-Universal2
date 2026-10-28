#import "../src/MHK/MHKMovie.h"
// Opens each movie of the given libraries and checks that AVFoundation can play it:
// prints "library id title seconds WxH playable".
int main(int argc, char **argv)
{
    int bad = 0;
    @autoreleasepool {
        for (int i = 1; i < argc; i++) {
            MHKArchive *archive = MHKArchiveOpen(argv[i]);
            if (!archive) { printf("%s NOT-MHK\n", argv[i]); bad++; continue; }
            uint16_t ids[512];
            uint32_t count = MHKArchiveResourceIDs(archive, MHK_TYPE('t', 'M', 'O', 'V'), ids, 512);
            for (uint32_t k = 0; k < count; k++) {
                AVURLAsset *asset = MHKMovieCreateAsset(archive, argv[i], ids[k]);
                NSArray *video = [asset tracksWithMediaType:AVMediaTypeVideo];
                CGSize size = [video count] ? [[video objectAtIndex:0] naturalSize] : CGSizeZero;
                BOOL ok = asset && [asset isPlayable] && size.width > 0 && CMTimeGetSeconds([asset duration]) > 0;
                printf("%s %u \"%s\" %.1fs %.0fx%.0f %s\n", argv[i], ids[k], [MHKMovieTitle(archive, ids[k]) ?: @"" UTF8String], asset ? CMTimeGetSeconds([asset duration]) : 0, size.width, size.height, ok ? "playable" : "FAIL");
                if (!ok) bad++;
                if (asset) MHKMovieRemoveFile(asset);
            }
            MHKArchiveClose(archive);
        }
    }
    return bad != 0;
}
