// The painting surface of the port: a bitmap that tools draw into, shown over
// an optional background picture.
#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, KPTool) {
    KPToolPencil,
    KPToolBrush,
    KPToolEraser,
    KPToolGreyscale,
    KPToolSolarize,
    KPToolPosterize,
    KPToolHueShift,
    KPToolNuclear,
    KPToolEmboss,
    KPToolEdge,
    KPToolStamp,
    KPToolMosaic,
    KPToolSmear,
    KPToolXRay,
    KPToolFill,
    KPToolLine,
    KPToolSpray,
    KPToolBlur,
    KPToolSepia,
    KPToolLighten,
    KPToolDarken,
    KPToolPinch,
    KPToolSpherize,
    KPToolRipple,
    KPToolWhirl,
    KPToolShear,
    KPToolPulse,
    KPToolFlip,
    KPToolFlipV,
    KPToolPointilize,
    KPToolColorize,
    KPToolAirbrush,
    KPToolSquare,
    KPToolCircle,
    KPToolKaleidoscope,
    KPToolSplat,
    KPToolBristle,
    KPToolRainbow,
    KPToolGradient,
    KPToolLeakyPen,
    KPToolLoopingLine,
    KPToolPattern,
    KPToolWavelet,
    KPToolBurlap,
    KPToolBubbles,
    KPToolSpiral,
    KPToolScratchyPen,
    KPToolGarland,
    KPToolWhispyCircle,
    KPToolTriSpin,
    KPToolExtrusion,
};

@interface KPCanvasView : NSView
@property (nonatomic, assign) KPTool tool;
@property (nonatomic, retain) NSColor *color;
@property (nonatomic, assign) CGFloat brushSize;
// The picture the paint sits on, drawn under the canvas and shown again by the eraser.
@property (nonatomic, retain) NSImage *backgroundImage;
// The picture the stamp tool puts down. White that touches the picture's edge
// becomes transparent; white inside the artwork stays.
- (void)setStampImage:(CGImageRef)image;
- (id)initWithFrame:(NSRect)frame size:(NSSize)pixelSize;
- (void)clear;
// Draws a stroke segment from one point to the next, in view coordinates.
- (void)strokeFrom:(NSPoint)from to:(NSPoint)to;
// Spiral: begin at a point (view coordinates), then every spiralStep draws the next segment of the spiral.
- (void)beginSpiralAt:(NSPoint)point;
- (void)spiralStep;
// The RGBA value of the paint at a view point (alpha 0 where nothing is painted).
- (NSColor *)paintColorAtPoint:(NSPoint)point;
@end
