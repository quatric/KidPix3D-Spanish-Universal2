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
@end
