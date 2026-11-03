// The Slide Show's list: a strip of slide thumbnails (96 points wide, the page's shape) with the slide's time under each. Click selects,
// double click calls openHandler (the slide goes back into the canvas), dragging a slide to a gap moves it, Delete removes the selected slide,
// Left and Right Arrow move the selection, D duplicates the selected slide, + and - change the selected slide's time by half a second (0.5 to 60). changeHandler is told after any edit (remove, move).
#import <Cocoa/Cocoa.h>
#import "KPSlideShow.h"

@interface KPSlideListView : NSView
- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show;
@property (nonatomic, assign) NSInteger selectedIndex;        // -1 for none
@property (nonatomic, copy) void (^openHandler)(NSUInteger index);
@property (nonatomic, copy) void (^changeHandler)(void);
- (NSRect)rectForSlide:(NSUInteger)index;
- (NSInteger)slideAtPoint:(NSPoint)point;                      // -1 between or beside slides
- (NSUInteger)dropIndexForPoint:(NSPoint)point;                // the gap (0 ... count) a slide dropped at the point would go before
- (NSSize)contentSize;                                         // what the strip needs, for a scroll view
@property (nonatomic, retain) KPSlideShow *slideShow;           // a new show clears the selection
@property (nonatomic, readonly, getter=isDragging) BOOL dragging;   // a slide is being dragged, now at dragPoint
@property (nonatomic, readonly) NSPoint dragPoint;
@end

@class KPEaselView;

// The slide show console's slides area (Picker.MHK), as the user guide's picture shows it: twelve numbered slide holders, four to a row (the
// empty holders of script 5058, the slide's picture in each holder's well), the chosen holder framed green (5092 + slot) with the Load Picture
// icon at its corner (the part of 5068 + slot the plain yellow frame 5080 + slot lacks), the holder under the pointer framed yellow, the
// insertion line of a dragged slide (5046 + slot) and the Show Next Row arrows in the pill at the right (5060 up, 5063 down, 5067 and 5066 when
// there is no row that way). It lies over the console in the console's own coordinates. Clicking an empty holder chooses it; its Load Picture
// icon (or a double click) loads a picture into it, the holders between the last slide and it becoming blank slides (shown as empty holders,
// skipped in play). The arrow keys move one holder (Up and Down a row), Command with them to
// the first, last, leftmost and rightmost holders, as the guide lists.
// In Edit Transitions mode (the guide's "Customizing options buttons appear on each slide") every slide's holder carries the Transition Effect
// Options arrow at its left (5131's arrows, pressed 5132 + slot), the Page Advance Options bar under the well (5105's bars, pressed 5106 + slot)
// and the Audio Options speaker at the bar's end (5118's, pressed 5119 + slot); a click on one calls optionHandler with the slide and which.
typedef NS_ENUM(NSInteger, KPSlideOption) { KPSlideOptionTransition, KPSlideOptionAdvance, KPSlideOptionAudio };

@interface KPLightboardView : KPSlideListView
- (id)initWithConsole:(KPEaselView *)console slideShow:(KPSlideShow *)show;
@property (nonatomic, copy) void (^loadHandler)(NSUInteger index);   // the Load Picture icon: index is the chosen holder, a slide or an empty one
@property (nonatomic) NSInteger firstRow;                             // the top row shown (rows of four)
@property (nonatomic, readonly) NSInteger rowCount;                   // every slide's row and a row with an empty holder, three at least
- (void)chooseHolder:(NSInteger)holder;                               // as the arrow keys choose: a slide, or past the last the first empty holder
- (NSInteger)holderAtPoint:(NSPoint)point;                            // the slide number (from 0) of the holder there, empty or not; -1 for none
- (NSRect)loadPictureRect;                                            // the chosen holder's Load Picture icon, NSZeroRect when none shows
- (NSRect)arrowRect:(BOOL)up;
@property (nonatomic, readonly) NSInteger chosenEmpty;                // the empty holder chosen (count ... ), -1 when a slide or nothing is
@property (nonatomic) BOOL editingTransitions;                        // the Edit Transitions switch is on: the slides show their option buttons
@property (nonatomic, copy) void (^optionHandler)(NSUInteger index, KPSlideOption option);
@property (nonatomic, copy) CGImageRef (^transitionIcon)(NSInteger kind);   // a slide's own transition's picture for its arrow's box (not retained), NULL for none
- (NSRect)optionRect:(KPSlideOption)option forSlide:(NSUInteger)index;   // that option button of a slide shown, NSZeroRect when the mode is off or the slide's row is not shown
@end

// The Saved Slide Shows tube at the bottom of the slide show console (the original's list of FUN_0007b5f4 on the class of FUN_00029246: items
// from script 5009, the list's frame 5239's): four shows at a time at 287 + 102k, 653, each a cartridge with its name on the bar under it in
// Lucida Grande 11, grey at rest (5009 + 3k), green for the open show and while pressed (5010 + 3k), yellow under the pointer (5011 + 3k); the
// arrows at the ends (left 5217, pressed 5218, dimmed 5224; right 5220, 5221, 5223) move it a show. A click calls openHandler with the path.
@interface KPSavedShowsTube : NSView
- (id)initWithConsole:(KPEaselView *)console;
@property (nonatomic, copy) NSArray *paths;                    // the shows, oldest first
@property (nonatomic, copy) NSString *currentPath;             // the open show's, framed green
@property (nonatomic) NSInteger firstItem;                     // the leftmost shown
@property (nonatomic, copy) void (^openHandler)(NSString *path);
- (NSRect)rectForItem:(NSUInteger)index;                       // NSZeroRect when not shown
- (NSInteger)itemAtPoint:(NSPoint)point;                       // -1 for none
- (NSRect)arrowRect:(BOOL)left;
- (void)roll:(int)way;                                         // the roll animation: 0 to the left (5240), 1 to the right (5241)
@property (nonatomic, readonly, getter=isRolling) BOOL rolling;
@end
