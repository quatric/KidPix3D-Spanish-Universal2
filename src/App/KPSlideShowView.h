// Plays a Slide Show: each page fitted in the view on black for its time, leaving into the next one during the last 0.4 seconds
// (not into the first page again unless looping). A timer ticks it in real use; tickBy: moves the clock by hand (tests).
// Keys: Space and Right Arrow go to the next slide, Left Arrow to the previous one, P pauses, Escape stops (the delegate block is told).
#import <Cocoa/Cocoa.h>
#import "KPSlideShow.h"
#import "KPTransition.h"

@interface KPSlideShowView : NSView
- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show;   // plays the show without its blank slides (a copy of it when it has some)
@property (nonatomic, readonly) NSUInteger currentIndex;
@property (nonatomic, readonly) double slideElapsed;          // seconds into the current slide
@property (nonatomic, readonly) double fade;                  // 0 ... 1: how far the next slide has faded in over this one
// How a slide leaves: Fade (the default) is the crossfade; any other KPTransition takes the slide away over the next one in that pattern.
// transitionSeconds (default 0.4, 0.1 ... 3) is how long it lasts, at the end of the slide's time.
@property (nonatomic, assign) KPTransition transition;
@property (nonatomic, assign) double transitionSeconds;
// The transition out of the current slide: the next slide's own (KPSlideShow transitionAtIndex:), else `transition` for `transitionSeconds`.
@property (nonatomic, readonly) KPTransition currentTransition;
// How the current slide gives way (KPSlideShow advanceAtIndex:, every slide a click or key with manualAdvance), and how long it stays: its
// seconds, its sound's length when it waits for the sound, INFINITY when it waits for a click or key (a double click then stops the show).
@property (nonatomic, readonly) KPSlideAdvance currentAdvance;
@property (nonatomic, readonly) double slideLength;
// Called once as each transition begins, with the transition and the slide it leaves; the app plays the transition's start sound.
@property (nonatomic, copy) void (^transitionHandler)(KPTransition kind, NSUInteger fromIndex);
// Slide sounds: a slide's sound starts when the slide comes on (at start for the first, on each change after that). soundEnabled (default YES)
// turns the audio off; soundStartCount and lastSoundIndex say what was started (for tests, whether or not the audio engine would play).
@property (nonatomic, assign) BOOL soundEnabled;
@property (nonatomic, readonly) NSUInteger soundStartCount;
@property (nonatomic, readonly) NSInteger lastSoundIndex;     // -1 before any
// Slide words: a slide's words (KPSlideShow textAtIndex:) are read aloud when it comes on if its own Play Text is on, else when readsText (the
// show's, default NO) is; in voiceIdentifier (nil: the system's), through textFilter (the Say It This Way pronunciations). A slide that gives way
// when its text has been read waits for the reading's end (textReadingFinished, which the speech's end calls), then plays its transition out.
@property (nonatomic, assign) BOOL readsText;
@property (nonatomic, copy) NSString *voiceIdentifier;
@property (nonatomic, copy) NSString *(^textFilter)(NSString *text);
@property (nonatomic, readonly) NSUInteger textStartCount;
@property (nonatomic, readonly) NSInteger lastTextIndex;      // -1 before any
@property (nonatomic, readonly, getter=isReadingText) BOOL readingText;
- (void)textReadingFinished;
@property (nonatomic, retain) NSColor *backgroundColor;      // what shows round a fitted page (default black)
@property (nonatomic, assign) BOOL loops;                     // after the last slide go back to the first (default NO)
@property (nonatomic, assign) BOOL paused;
@property (nonatomic, assign) BOOL manualAdvance;             // the slides' times do not run: a click, Space or an arrow changes slide (a click on the last one ends the show)
@property (nonatomic, readonly) BOOL finished;                // the last slide's time ran out (never when looping)
@property (nonatomic, copy) void (^stopHandler)(void);       // Escape, or the end of the show
- (void)tickBy:(double)seconds;
- (void)nextSlide;
- (void)previousSlide;
- (void)start;                                                 // begins the timer (30 a second)
- (void)stop;
@end

// Prints a Slide Show (the console's Print button): one slide to a page, each fitted into the page's imageable area and centred. The view is the
// size of the paper's imageable area, so NSPrintOperation asks it for one page per slide.
@interface KPSlideShowPrintView : NSView
- (id)initWithSlideShow:(KPSlideShow *)show pageSize:(NSSize)size;
@property (nonatomic, readonly) NSUInteger pageCount;
@end
