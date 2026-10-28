#import "../src/App/KPToonView.h"
#import "../src/MHK/MHK.h"
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

static NSData *Snapshot(NSView *v)
{
    NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:[v bounds]];
    [v cacheDisplayInRect:[v bounds] toBitmapImageRep:rep];
    return [NSData dataWithBytes:[rep bitmapData] length:[rep bytesPerRow] * [rep pixelsHigh]];
}

int main(int argc, char **argv)
{
    int fails = 0;
    @autoreleasepool {
        [NSApplication sharedApplication];
        // Plays the first toon of the given 2D toon library and of the given 3D toon library.
        MHKArchive *flat = MHKArchiveOpen(argv[1]);
        size_t length;
        const uint8_t *data = MHKArchiveResourceData(flat, MHK_TYPE('t', 'S', 'W', 'F'), 2, &length);
        MHKSWF *swf = MHKSWFCreate(data, length);
        KPToonView *view = [[KPToonView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
        [view playSWF:swf];
        CHECK([view frameCount] > 10 && [view currentFrame] == 0);
        NSData *first = Snapshot(view);
        for (int i = 0; i < 12; i++) [view advance];
        CHECK([view currentFrame] == 12);
        CHECK(![first isEqualToData:Snapshot(view)]);
        for (size_t i = 12; i < [view frameCount]; i++) [view advance];
        CHECK([view currentFrame] == 0); // wrapped
        CHECK([first isEqualToData:Snapshot(view)]);
        [view stop];
        MHKArchiveClose(flat);

        MHKArchive *deep = MHKArchiveOpen(argv[2]);
        data = MHKArchiveResourceData(deep, MHK_TYPE('t', '3', 'D', 'A'), 1, &length);
        MHK3DA *toon = MHK3DACreate(data, length);
        [view play3D:toon framesPerSecond:12];
        CHECK([view frameCount] > 5);
        first = Snapshot(view);
        for (int i = 0; i < 5; i++) [view advance];
        CHECK(![first isEqualToData:Snapshot(view)]);
        [view stop];
        [view play3D:NULL framesPerSecond:12];
        MHKArchiveClose(deep);
        printf(fails ? "%d failures\n" : "all passed\n", fails);
    }
    return fails != 0;
}
