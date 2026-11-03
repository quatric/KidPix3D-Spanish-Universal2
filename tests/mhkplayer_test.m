// MHKPlayer's timing and sounds as the engine's sprite step (FUN_00161d4b) reads a tSCR: op 4 is the milliseconds a frame stays (100 before
// any), op 3 plays tWAV argument + the script's cel set word, in the frame after the last frame end, every one of them.
#import "../src/MHK/MHKPlayer.h"
#import <Foundation/Foundation.h>
#include <stdio.h>
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)

static MHKArchive *Open(const char *res, const char *path)
{
    return MHKArchiveOpen([[[NSString stringWithUTF8String:res] stringByAppendingPathComponent:[NSString stringWithUTF8String:path]] fileSystemRepresentation]);
}

int main(void)
{
    @autoreleasepool {
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("mhkplayer: skipped (no KP3D_RESOURCES)"); return 0; }
        uint16_t s[4];
        MHKArchive *splash = Open(res, "en.lproj/Data/Splash.MHK");
        MHKPlayer *card = splash ? MHKPlayerCreate(splash, 1001) : NULL;
        CHECK(card != NULL, "Splash 1001 loads");
        if (card) {
            CHECK(MHKPlayerFrameDelay(card, 0) == 90 && MHKPlayerFrameDelay(card, 71) == 90, "the card's frames stay 90 ms");
            CHECK(MHKPlayerSoundBase(card) == 1000, "Splash's sounds are numbered from its cel set, 1000");
            CHECK(MHKPlayerSoundsAtFrame(card, 26, s, 4) == 1 && s[0] == 1000, "tWAV 1000 starts with frame 26");
            CHECK(MHKPlayerSoundsAtFrame(card, 25, s, 4) == 0, "and not before");
            MHKPlayerFree(card);
        }
        if (splash) MHKArchiveClose(splash);
        MHKArchive *big = Open(res, "Data/BigPicker.MHK");
        MHKPlayer *open = big ? MHKPlayerCreate(big, 1500) : NULL;
        CHECK(open != NULL, "BigPicker 1500 loads");
        if (open) {
            CHECK(MHKPlayerFrameDelay(open, 0) == 30, "the colour picker opens at 30 ms a frame");
            CHECK(MHKPlayerSoundsAtFrame(open, 0, s, 4) == 1 && s[0] == 1501, "with its pop, tWAV 1501, at once");
            MHKPlayerFree(open);
        }
        if (big) MHKArchiveClose(big);
        MHKArchive *anims = Open(res, "Data/Tools/Anims.MHK");
        MHKPlayer *a = anims ? MHKPlayerCreate(anims, 24318) : NULL;
        CHECK(a != NULL, "Anims 24318 loads");
        if (a) {
            CHECK(MHKPlayerSoundsAtFrame(a, 1, s, 4) == 1 && s[0] == 24301, "24318 cues 24301 with frame 1");
            CHECK(MHKPlayerSoundsAtFrame(a, 13, s, 4) == 1 && s[0] == 24302, "and 24302 with frame 13");
            MHKPlayerFree(a);
        }
        MHKPlayer *b = anims ? MHKPlayerCreate(anims, 24309) : NULL;
        if (b) {
            int cues = 0;
            for (uint32_t f = 0; f < MHKPlayerFrameCount(b); f++) cues += (int)MHKPlayerSoundsAtFrame(b, f, s, 4);
            CHECK(cues == 3, "24309's three pops all play");
            MHKPlayerFree(b);
        }
        if (anims) MHKArchiveClose(anims);
        MHKArchive *tp = Open(res, "en.lproj/Data/Tools/Tp.MHK");
        MHKPlayer *slow = tp ? MHKPlayerCreate(tp, 18376) : NULL;
        if (slow) { CHECK(MHKPlayerFrameDelay(slow, 0) == 500, "Tp 18376 asks for 500 ms"); MHKPlayerFree(slow); }
        MHKPlayer *arrow = tp ? MHKPlayerCreate(tp, 18029) : NULL;
        if (arrow) { CHECK(MHKPlayerSoundsAtFrame(arrow, 0, s, 4) == 1 && s[0] == 18000, "the gallery's held arrow plays 18000"); MHKPlayerFree(arrow); }
        if (tp) MHKArchiveClose(tp);
    }
    printf("mhkplayer: %d failures\n", fails);
    return fails != 0;
}
