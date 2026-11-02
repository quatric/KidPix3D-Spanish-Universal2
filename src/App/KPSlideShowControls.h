// RSlideShowFloatingWindowController: the small floating Previous / Stop / Next panel shown over a running slide show.
#import <Cocoa/Cocoa.h>

// Event codes passed to the handler: the control numbers 1 (previous), 2 (stop) and 3 (next) are the original's;
// mouse enter/exit (4, 5) are inferred.
enum { KPSlideControlPrevious = 1, KPSlideControlStop = 2, KPSlideControlNext = 3, KPSlideControlMouseEntered = 4, KPSlideControlMouseExited = 5 };

@interface KPSlideShowControls : NSObject
@property(readonly) NSPanel *panel;
- (void)setEventsHandler:(void (^)(int event))handler;
- (void)setControl:(int)control enabled:(BOOL)enabled;     // 1 = previous, 3 = next, others ignored
- (void)setCanvasRect:(NSRect)rect;                          // keeps the panel centred under the picture
- (NSView *)detachBar;                                        // the buttons out of the panel, to lay over a show playing inside a window
- (void)previousPushed:(id)sender;
- (void)stopPushed:(id)sender;
- (void)nextPushed:(id)sender;
@end
