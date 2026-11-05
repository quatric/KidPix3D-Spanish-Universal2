// The picture of the Stamp Editor: the stamp's 32 by 32 pixels, each a cell of a grid (8 points across in the 256 point view), painted a whole pixel
// at a time with the pencil (one) or the brush (3 by 3), wiped white by the eraser, turned a quarter, flipped, and put back as it was loaded (one undo step is kept).
#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, KPStampPaintTool) { KPStampPaintPencil, KPStampPaintBrush };

@interface KPStampPaintView : NSView
- (instancetype)initWithFrame:(NSRect)frame stampImage:(CGImageRef)image;   // nil starts white; the image is fitted in the bitmap
@property (nonatomic, assign) KPStampPaintTool tool;
@property (nonatomic, retain) NSColor *color;
@property (nonatomic, copy) void (^changeHandler)(void);       // after any change, for the preview
- (CGImageRef)copyImage;                                       // the bitmap as an image (the caller releases it)
- (void)paintFrom:(NSPoint)from to:(NSPoint)to;                // in bitmap pixels, from the top left
- (void)clear;                                                 // the eraser: the whole picture white, as the original's does
- (void)rotate;                                                // a quarter turn clockwise
- (void)flip;                                                  // left to right
- (void)undo;
- (void)restoreOriginal;
@end
