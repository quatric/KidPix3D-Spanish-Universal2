// The original's interface: Easel.MHK, the 1024 x 768 console with the library ovals, the tool wells, the colour wheel and the buttons around
// the drawing area. The background is tBMP 1000; the buttons are the records of MBTN 75 (four 16 bit ids per record: normal, pressed and two
// more tSCR scripts, a message, the rect in the script), their pictures frame 0 of those scripts; a press plays the tWAV the pressed script's
// sound op (op 3, first argument + 1000) names. Needs the app's Resources folder (KP3D_RESOURCES) for en.lproj/Data/Easel.MHK.
#import <Cocoa/Cocoa.h>

@interface KPEaselView : NSView
// nil when the archive is missing.
+ (instancetype)easelViewWithResourcesPath:(NSString *)resources;
@property(copy) void (^messageHandler)(int message);    // called when a button is released over itself
@property(readonly) NSRect drawingRect;                  // the white area of the picture, view coordinates (flipped: origin at the top)
@property(readonly) NSUInteger buttonCount;
- (NSArray *)buttonMessages;
- (NSRect)rectForMessage:(int)message;                   // NSZeroRect when there is none
- (void)pressMessage:(int)message;                       // a click on that button (for tests): sound, pressed art, then the handler
- (NSString *)lastSoundName;                             // the tWAV id the last press played, for tests
- (void)setSoundEnabled:(BOOL)enabled;
@end
