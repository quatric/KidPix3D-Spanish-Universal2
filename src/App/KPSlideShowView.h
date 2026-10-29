// Plays a Slide Show: each page fitted in the view on black for its time, leaving into the next one during the last 0.4 seconds
// (not into the first page again unless looping). A timer ticks it in real use; tickBy: moves the clock by hand (tests).
// Keys: Space and Right Arrow go to the next slide, Left Arrow to the previous one, P pauses, Escape stops (the delegate block is told).
#import <Cocoa/Cocoa.h>
#import "KPSlideShow.h"
#import "KPTransition.h"

@interface KPSlideShowView : NSView
- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show;
@property (nonatomic, readonly) NSUInteger currentIndex;
@property (nonatomic, readonly) double slideElapsed;          // seconds into the current slide
@property (nonatomic, readonly) double fade;                  // 0 ... 1: how far the next slide has faded in over this one
// How a slide leaves: Fade (the default) is the crossfade; any other KPTransition takes the slide away over the next one in that pattern.
// transitionSeconds (default 0.4, 0.1 ... 3) is how long it lasts, at the end of the slide's time.
@property (nonatomic, assign) KPTransition transition;
@property (nonatomic, assign) double transitionSeconds;
@property (nonatomic, assign) BOOL loops;                     // after the last slide go back to the first (default NO)
@property (nonatomic, assign) BOOL paused;
@property (nonatomic, readonly) BOOL finished;                // the last slide's time ran out (never when looping)
@property (nonatomic, copy) void (^stopHandler)(void);       // Escape, or the end of the show
- (void)tickBy:(double)seconds;
- (void)nextSlide;
- (void)previousSlide;
- (void)start;                                                 // begins the timer (30 a second)
- (void)stop;
@end
