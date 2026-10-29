#import "KPSoundPlayer.h"
#import "../MHK/MHKScript.h"
#import <AVFoundation/AVFoundation.h>

@implementation KPSoundPlayer {
    AVAudioEngine *_engine;
    AVAudioPlayerNode *_node;
    BOOL _loops;
}

- (void)dealloc
{
    [self stop];
    [super dealloc];
}

- (void)stop
{
    [_node stop];
    [_engine stop];
    [_node release];
    [_engine release];
    _node = nil;
    _engine = nil;
}

- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive
{
    return [self playSound:soundID fromArchive:archive loop:NO];
}

- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive loop:(BOOL)loop
{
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
    AVAudioFormat *format = [[[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:rate channels:1 interleaved:NO] autorelease];
    AVAudioPCMBuffer *buffer = [[[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:(AVAudioFrameCount)count] autorelease];
    buffer.frameLength = (AVAudioFrameCount)count;
    float *out = buffer.floatChannelData[0];
    for (size_t i = 0; i < count; i++)
        out[i] = samples[i] / 32768.0f;
    [self stop];
    _engine = [[AVAudioEngine alloc] init];
    _node = [[AVAudioPlayerNode alloc] init];
    [_engine attachNode:_node];
    [_engine connect:_node to:_engine.mainMixerNode format:format];
    NSError *error = nil;
    if (![_engine startAndReturnError:&error]) {
        NSLog(@"audio engine did not start: %@", error);
        [self stop];
        return 0;
    }
    [_node scheduleBuffer:buffer atTime:nil options:_loops ? AVAudioPlayerNodeBufferLoops : 0 completionHandler:nil];
    [_node play];
    return (NSTimeInterval)count / rate;
}

@end
