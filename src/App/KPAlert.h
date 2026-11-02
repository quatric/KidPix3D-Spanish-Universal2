// The original's own alert (Resources/AlertBgImages): a blue panel in a nine piece frame with its pill buttons (Buttons/btn_*_bg, the
// first button drawn in the highlighted blue), the message in white over the explanation, and ButtonSound.aiff on a press.
#import <Cocoa/Cocoa.h>

@interface KPAlert : NSObject
// Runs the alert modally over `window` and returns the index of the button pressed (Return presses the first, Escape the last), or -1 when the
// art is missing (the caller shows a standard alert then).
+ (NSInteger)runWithMessage:(NSString *)message information:(NSString *)information buttons:(NSArray<NSString *> *)titles
                  resources:(NSString *)resources overWindow:(NSWindow *)window;
@end
