// The colour picker of Data/BigPicker.MHK: tBMP 1500 (152 x 146) is the hexagon mask of the swatches. The mask is filled here with a colour wheel (hue
// around the centre, paler in the middle, darker toward the rim) quantised to one colour per swatch; the original's own swatch colours are not read from
// the archive. Pressing a swatch picks its colour.
#import <Cocoa/Cocoa.h>

@interface KPColorPicker : NSView
// nil when BigPicker.MHK is missing.
+ (instancetype)pickerWithResourcesPath:(NSString *)resources;
@property(copy) void (^pickHandler)(NSColor *color);
// The swatch colour at a point of the view (bottom-left origin), nil between swatches.
- (NSColor *)colorAtPoint:(NSPoint)point;
@end
