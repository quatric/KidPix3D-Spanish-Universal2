// The start-up card of en.lproj/Data/Splash.MHK: tSCR 1001, 72 frames of "Mac OS X version by Software MacKiev" at tempo 90 (played here
// at tempo / 3 frames a second), with tWAV 1000 (the sound op's argument 0 + 1000). Click or any key closes it, as does the end of the script.
#import <Cocoa/Cocoa.h>

@interface KPSplash : NSObject
// nil when Splash.MHK is missing.
+ (instancetype)splashWithResourcesPath:(NSString *)resources;
@property(readonly) NSUInteger frameCount;
@property(readonly) NSUInteger currentFrame;
@property(readonly) NSWindow *window;
@property(assign) BOOL fullScreen;                // cover the whole main screen in black with the card centred at its own size (scaled down to fit)
@property(copy) void (^completion)(void);         // once, when the card closes
- (void)show;                                     // opens the window, starts the sound and the frames
- (void)stepFrame;                                // one frame forward (the timer calls it; tests too); closes after the last
- (BOOL)beginStartupMovie;                        // after the card: the start-up movie in the same window (NO when it is skipped or missing)
- (CGImageRef)copyMovieImageAtTick:(NSUInteger)tick;   // the movie's stage at a tick (10 a second); the caller releases it
- (NSUInteger)startupMovieTicks;
- (BOOL)beginCountdown;                           // after the card: the spoken countdown, then the movie (the movie at once when speech is off)
- (void)skip;                                     // a click or key: on to the next of card, countdown, movie, then close
- (void)close;
@end
