// Plays Kid Pix 'tWAV' sounds (decoded by the Mohawk library) through the
// system audio output.
#import <Foundation/Foundation.h>
#import "../MHK/MHK.h"

@interface KPSoundPlayer : NSObject
// Starts sound resource soundID of the archive. Returns the sound's length in
// seconds, or 0 if it cannot be decoded or the audio engine will not start.
- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive;
// Starts mono 16 bit samples (a sound object's data); the length in seconds, or 0 when the audio engine will not start.
- (NSTimeInterval)playSamples:(const int16_t *)samples count:(size_t)count rate:(unsigned)rate;
// The same, repeating until stop (a tool's loop sound).
- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive loop:(BOOL)loop;
- (void)stop;
@end
