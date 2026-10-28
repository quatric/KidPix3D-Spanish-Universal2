// Plays a toon: the frames of a tSWF (2D) or t3DA (3D) animation, looping at the animation's rate.
#import <Cocoa/Cocoa.h>
#include "../MHK/MHKSWF.h"
#include "../MHK/MHK3DA.h"

@interface KPToonView : NSView
// The view takes over the animation and frees it. The SWF's data is copied; the 3D toon's data must
// stay valid while it plays.
- (void)playSWF:(MHKSWF *)swf;
- (void)play3D:(MHK3DA *)toon framesPerSecond:(double)rate;
@property (nonatomic, readonly) size_t currentFrame;
@property (nonatomic, readonly) size_t frameCount;
// Shows the next frame, wrapping to the first.
- (void)advance;
- (void)stop;
@end
