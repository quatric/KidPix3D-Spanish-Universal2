// The picture of the Stamp Editor: a 128 by 128 bitmap shown at twice its size and painted with the pencil, the brush or the eraser, turned a quarter,
// flipped, and put back as it was loaded (one undo step is kept).
#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, KPStampPaintTool) { KPStampPaintPencil, KPStampPaintBrush, KPStampPaintEraser };

@interface KPStampPaintView : NSView
- (instancetype)initWithFrame:(NSRect)frame stampImage:(CGImageRef)image;   // nil starts white; the image is fitted in the bitmap
@property (nonatomic, assign) KPStampPaintTool tool;
@property (nonatomic, retain) NSColor *color;
@property (nonatomic, copy) void (^changeHandler)(void);       // after any change, for the preview
- (CGImageRef)copyImage;                                       // the bitmap as an image (the caller releases it)
- (void)paintFrom:(NSPoint)from to:(NSPoint)to;                // in bitmap pixels, from the top left
- (void)rotate;                                                // a quarter turn clockwise
- (void)flip;                                                  // left to right
- (void)undo;
- (void)restoreOriginal;
@end
