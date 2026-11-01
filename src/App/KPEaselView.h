// The original's interface: Easel.MHK, the 1024 x 768 console with the library ovals, the tool wells, the colour wheel and the buttons around
// the drawing area. The background is tBMP 1000; the buttons are the records of MBTN 75 (four 16 bit ids per record: normal, pressed and two
// more tSCR scripts, a message, the rect in the script), their pictures frame 0 of those scripts; a press plays the tWAV the pressed script's
// sound op (op 3, first argument + 1000) names. Needs the app's Resources folder (KP3D_RESOURCES) for en.lproj/Data/Easel.MHK.
#import <Cocoa/Cocoa.h>

@interface KPEaselView : NSView
// nil when the archive is missing.
+ (instancetype)easelViewWithResourcesPath:(NSString *)resources;
// The slide show's console: en.lproj/Data/Picker.MHK, the 1024 x 768 picture tBMP 5000 and the buttons of MBTN 888 (28 records; the twelve
// slide holders, records 8 to 19, have no art of their own). Same behaviour as the paint console, without a drawing area.
+ (instancetype)slideShowViewWithResourcesPath:(NSString *)resources;
// One of the original's dialogs, en.lproj/Data/<name>.MHK (EnterName, EnterSnd, SlideShow, TimerSettings, TransSound, RDlgLogin, RFlattenDlg,
// RPickBgColorDlg, RPronounceDlg, RABCTextDlg, StampEd, PickerUndo): the lowest tSCR is the dialog's picture, the first MBTN its buttons. The view is
// the size of the picture and the button rects are moved to it. nil when the archive has no such script. The dialog's own sounds start with the
// picture's id.
+ (instancetype)dialogViewWithResourcesPath:(NSString *)resources name:(NSString *)name;
// A press on the picture itself (no button there), in view coordinates: the colour wheel and the like, which have no MBTN record.
@property(copy) void (^pictureHandler)(NSPoint point);
@property(copy) void (^messageHandler)(int message);    // called when a button is released over itself
@property(readonly) NSRect drawingRect;                  // the white area of the picture, view coordinates (flipped: origin at the top)
@property(readonly) NSUInteger buttonCount;
- (NSArray *)buttonMessages;
- (BOOL)hasButtonAtPoint:(NSPoint)p;                     // an opaque spot of a button's art, in this view's coordinates
- (NSRect)rectForMessage:(int)message;                   // NSZeroRect when there is none
- (void)pressMessage:(int)message;                       // a click on that button (for tests): sound, pressed art, then the handler
- (NSString *)lastSoundName;                             // the tWAV id the last press played, for tests
- (void)setSoundEnabled:(BOOL)enabled;
// The tool tray at the bottom of the console: a button table of en.lproj/Data/Tools/Tp.MHK (MBTN 678, 926, 9383, 9384, 9385...) with the
// tray's backdrop script (18039...) drawn first; the rects of both are console coordinates. Passing 0 for the table clears the tray.
// Returns the number of buttons made (0 when Tp.MHK or the table is missing).
- (NSUInteger)showTrayTable:(int)mbtn backdrop:(int)script;
@property(copy) void (^trayHandler)(int message);        // a tray button released over itself
@property(readonly) int trayTable;
- (NSArray *)trayMessages;
- (void)pressTrayMessage:(int)message;
@end
