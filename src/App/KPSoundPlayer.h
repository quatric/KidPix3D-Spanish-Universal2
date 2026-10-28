// Plays Kid Pix 'tWAV' sounds (decoded by the Mohawk library) through the
// system audio output.
#import <Foundation/Foundation.h>
#import "../MHK/MHK.h"

@interface KPSoundPlayer : NSObject
// Starts sound resource soundID of the archive. Returns the sound's length in
// seconds, or 0 if it cannot be decoded or the audio engine will not start.
- (NSTimeInterval)playSound:(uint16_t)soundID fromArchive:(MHKArchive *)archive;
- (void)stop;
@end
