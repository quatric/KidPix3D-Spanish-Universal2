#import "KPSoundPlayer.h"
#import "../MHK/MHKScript.h"
#import <AVFoundation/AVFoundation.h>

@implementation KPSoundPlayer {
    AVAudioPlayer *_player;
    BOOL _loops;
}

- (void)dealloc
{
    [self stop];
    [super dealloc];
}

- (void)stop
{
    [_player stop];
    [_player release];
    _player = nil;
}

- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive
{
    return [self playSound:soundID fromArchive:archive loop:NO];
}

- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive loop:(BOOL)loop
{
    if (getenv("KP3D_SOUNDLOG")) NSLog(@"sound %u%@\n%@", soundID, loop ? @" (loop)" : @"", [[NSThread callStackSymbols] subarrayWithRange:NSMakeRange(1, MIN((NSUInteger)14, [[NSThread callStackSymbols] count] - 1))]);
    size_t length;
    const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'W', 'A', 'V'), soundID, &length);
    int16_t *samples = NULL;
    unsigned rate = 0;
    size_t count = data ? MHKSoundDecode(data, length, &samples, &rate) : 0;
    _loops = loop;
    NSTimeInterval seconds = count && rate ? [self playSamples:samples count:count rate:rate] : 0;
    _loops = NO;
    free(samples);
    return seconds;
}

- (NSTimeInterval)playSamples:(const int16_t *)samples count:(size_t)count rate:(unsigned)rate
{
    if (!samples || !count || !rate) return 0;
    // An in-memory 16 bit mono WAV through AVAudioPlayer: output only. (An AVAudioEngine makes macOS ask for the microphone.)
    uint32_t dataBytes = (uint32_t)(count * 2), byteRate = rate * 2;
    NSMutableData *wav = [NSMutableData dataWithCapacity:44 + dataBytes];
    uint32_t riffSize = 36 + dataBytes, fmtSize = 16, rateLE = rate;
    uint16_t pcm = 1, channels = 1, blockAlign = 2, bits = 16;
    [wav appendBytes:"RIFF" length:4]; [wav appendBytes:&riffSize length:4];
    [wav appendBytes:"WAVEfmt " length:8]; [wav appendBytes:&fmtSize length:4];
    [wav appendBytes:&pcm length:2]; [wav appendBytes:&channels length:2];
    [wav appendBytes:&rateLE length:4]; [wav appendBytes:&byteRate length:4];
    [wav appendBytes:&blockAlign length:2]; [wav appendBytes:&bits length:2];
    [wav appendBytes:"data" length:4]; [wav appendBytes:&dataBytes length:4];
    [wav appendBytes:samples length:dataBytes];
    [self stop];
    NSError *error = nil;
    _player = [[AVAudioPlayer alloc] initWithData:wav error:&error];
    if (!_player) {
        NSLog(@"audio player did not start: %@", error);
        return 0;
    }
    _player.numberOfLoops = _loops ? -1 : 0;
    [_player play];
    return (NSTimeInterval)count / rate;
}

@end
