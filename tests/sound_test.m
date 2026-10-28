#import "../src/App/KPSoundPlayer.h"
// sound_test archive soundID: decodes, starts the audio engine, plays 0.5 s.
int main(int argc, char **argv)
{
    @autoreleasepool {
        MHKArchive *a = MHKArchiveOpen(argv[1]);
        KPSoundPlayer *p = [[KPSoundPlayer alloc] init];
        NSTimeInterval d = a ? [p playSound:(uint16_t)atoi(argv[2]) fromArchive:a] : 0;
        printf("duration %.2f s\n", d);
        if (d > 0) [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
        [p stop];
        return d > 0 ? 0 : 1;
    }
}
