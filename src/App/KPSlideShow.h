// A Slide Show: an ordered list of pages (the flattened pictures) each shown for a number of seconds, like the original's Slide Show projects.
// It saves as a resource archive (one tBMP per page, ids 1 ... n, a PNG-packed bitmap, and a private kSLD resource holding the durations),
// and exports as a QuickTime movie (each slide one frame held for its time, optionally half size) through QDMovieWriter.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface KPSlideShow : NSObject
@property (nonatomic, readonly) NSUInteger count;
// Appends a page (the image is retained); seconds are clamped to 0.5 ... 60. NO for a NULL image or more than 1000 slides.
- (BOOL)addPage:(CGImageRef)image seconds:(double)seconds;
- (BOOL)insertPage:(CGImageRef)image seconds:(double)seconds atIndex:(NSUInteger)index;
- (BOOL)removePageAtIndex:(NSUInteger)index;
- (BOOL)replacePageAtIndex:(NSUInteger)index withImage:(CGImageRef)image;   // a new picture for a slide; its time, sound, name and options stay
// Blank slides: the console's holders between slides that have no picture (the user guide: "If you have blank slides between slides, the
// slide show will skip them"). A blank counts as a slide here (its index is its holder's) with no picture (pageAtIndex: NULL) and 0 seconds;
// none comes after the last picture. Putting a picture in a holder past the last fills the holders between with blanks; removing or moving
// slides drops the blanks left at the end. Saved as a page with no tBMP and 0 seconds in kSLD; the registry's page index is the holder.
- (BOOL)isBlankAtIndex:(NSUInteger)index;
- (BOOL)addPage:(CGImageRef)image seconds:(double)seconds atHolder:(NSUInteger)holder;   // into a blank holder (taking the seconds), a holder past the last, or before a slide
- (KPSlideShow *)slideShowWithoutBlanks;                     // what plays: the slides with pictures, sharing their images and options; self when there are no blanks
// A slide's name (the picture's, shown under its holder on the console), nil for none. Saved as kNAM 1.
- (NSString *)nameAtIndex:(NSUInteger)index;
- (BOOL)setName:(NSString *)name atIndex:(NSUInteger)index;
// A slide's words (its page's text objects when it was made), read aloud by Play Text, nil for none. Saved as kTXT 1.
- (NSString *)textAtIndex:(NSUInteger)index;
- (BOOL)setText:(NSString *)text atIndex:(NSUInteger)index;
- (BOOL)movePageFromIndex:(NSUInteger)from toIndex:(NSUInteger)to;
- (CGImageRef)pageAtIndex:(NSUInteger)index;                  // not retained
- (double)secondsAtIndex:(NSUInteger)index;
- (BOOL)setSeconds:(double)seconds atIndex:(NSUInteger)index;
- (BOOL)setSecondsForAllSlides:(double)seconds;               // NO for an empty show
- (BOOL)movePage:(NSUInteger)from before:(NSUInteger)index;   // index may be count (to the end): the way a list drag drops a slide
// A slide's sound: mono 16 bit samples and a rate, started when the slide comes on screen (replacing a sound already there; NULL samples or a
// count of 0 remove it). Saved with the show as tWAV (ids = slide number from 1) and mixed into the exported movie at the slide's start time.
- (BOOL)setSoundSamples:(const int16_t *)samples count:(size_t)count rate:(unsigned)rate atIndex:(NSUInteger)index;
- (BOOL)hasSoundAtIndex:(NSUInteger)index;
- (NSData *)soundSamplesAtIndex:(NSUInteger)index;            // native int16
- (unsigned)soundRateAtIndex:(NSUInteger)index;
// The transition into a slide (the guide's Transition Effect Options arrow "changes the transition into that slide"): a KPTransition number,
// KPSlideNoTransition, KPSlideRandomTransition, or KPSlideShowsTransition (the default) for the show's own. Saved as kTRN 1.
enum { KPSlideShowsTransition = -100, KPSlideNoTransition = -1, KPSlideRandomTransition = -2 };
- (NSInteger)transitionAtIndex:(NSUInteger)index;
- (BOOL)setTransition:(NSInteger)kind atIndex:(NSUInteger)index;
- (BOOL)setTransitionForAllSlides:(NSInteger)kind;             // one undo step; NO for an empty show
// The sound of the transition into a slide: a place in the sound picker (0 ... 29, TransitionSounds.MHK tWAV 12000 + n), KPSlideTransitionsOwnSound
// (the transition's own), KPSlideNoSound, KPSlideRandomSound, or KPSlideShowsTransitionSound (the default) for the show's. Saved as kTSN 1.
enum { KPSlideShowsTransitionSound = -100, KPSlideTransitionsOwnSound = -1, KPSlideNoSound = -2, KPSlideRandomSound = -3 };
- (NSInteger)transitionSoundAtIndex:(NSUInteger)index;
- (BOOL)setTransitionSound:(NSInteger)sound atIndex:(NSUInteger)index;
// How a slide gives way to the next (the guide's Advance to Next Slide): after its seconds (the default), on a mouse click, on a key, when its
// text has been read (its seconds when it has none or Play Text is off), or when its sound ends (its seconds when it has none). Saved as kADV 1.
typedef NS_ENUM(NSInteger, KPSlideAdvance) { KPSlideAdvanceTimer, KPSlideAdvanceClick, KPSlideAdvanceKey, KPSlideAdvanceText, KPSlideAdvanceSound };
- (KPSlideAdvance)advanceAtIndex:(NSUInteger)index;
- (BOOL)setAdvance:(KPSlideAdvance)advance atIndex:(NSUInteger)index;
- (BOOL)setAdvanceForAllSlides:(KPSlideAdvance)advance;        // one undo step; NO for an empty show
- (double)soundSecondsAtIndex:(NSUInteger)index;               // the slide's sound's length, 0 for none
// A slide's audio options (the guide's Audio Options: Play Sound, Play Text): KPSlideShowsAudio (the default) for the show's own, else a mask
// of KPSlideAudioSound and KPSlideAudioText. Saved as kAUD 1.
enum { KPSlideShowsAudio = -1, KPSlideAudioSound = 1, KPSlideAudioText = 2 };
- (NSInteger)audioAtIndex:(NSUInteger)index;
- (BOOL)setAudio:(NSInteger)audio atIndex:(NSUInteger)index;
- (BOOL)setAudioForAllSlides:(NSInteger)audio;                 // one undo step; NO for an empty show
- (double)startSecondsAtIndex:(NSUInteger)index;              // when the slide comes on in the show
@property (nonatomic, readonly) double totalSeconds;
// Undo and redo of edits to the list (add, insert, remove, move, times, sounds), 20 deep; a new edit clears the redo states.
- (BOOL)undo;
- (BOOL)redo;
@property (nonatomic, readonly) BOOL canUndo;
@property (nonatomic, readonly) BOOL canRedo;
- (BOOL)saveToPath:(NSString *)path;
+ (KPSlideShow *)slideShowAtPath:(NSString *)path;            // nil when the file is not a slide show
// The original's registry form of a slide show (decoded from KPSlideShowRegistryParser): an XML <document> with <formatVersion> (low 16 bits the
// modification version, high 16 the compatibility version), <libraryVersion>, <author>, <creator>, <slides> holding one <page> per slide with
// <index>, <name>, <documentName> (the page's picture, a PNG in the "<name> Pages" folder beside the file), <transitionName>, <advanceType>
// ("timer") and <advanceTime> seconds, then <currentSlideDocumentName> and <defaultOptions>. Whether the original writes these as child
// elements, and its sound references, are not decoded: slide sounds are not written. `transition` is the show-wide transition name.
- (BOOL)saveRegistryToPath:(NSString *)path transitionName:(NSString *)transition;
+ (KPSlideShow *)slideShowFromRegistryAtPath:(NSString *)path transitionName:(NSString **)transition;
// The movie: every slide at the size of the first (others are drawn to fit, centred on white), even dimensions, halved when `reduced`.
- (BOOL)exportMovieToPath:(NSString *)path reduced:(BOOL)reduced;
// The same with each slide leaving into the next through a transition (a KPTransition number) of `transitionSeconds` (0.1 ... 3, taken from
// the end of the slide's time, at 12 frames a second); 0 seconds cuts. The last slide just ends. Fade is the crossfade.
- (BOOL)exportMovieToPath:(NSString *)path reduced:(BOOL)reduced transition:(NSInteger)transition seconds:(double)transitionSeconds;
@end
