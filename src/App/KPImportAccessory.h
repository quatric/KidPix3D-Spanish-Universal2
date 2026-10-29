// RImportGraphicAccessoryViewController: the Open panel's accessory for importing a picture: file type filter, a preview of
// the picture on the canvas, and how it fills it (stretch / fit without stretching / centred at original size / repeated).
#import <Cocoa/Cocoa.h>

enum { KPImportStretch = 0, KPImportFit = 1, KPImportCenter = 2, KPImportRepeat = 3 };

@interface KPImportAccessory : NSObject
// types: display name -> file extension. canvasSize: the page the preview is drawn at.
- (instancetype)initWithPanel:(NSOpenPanel *)panel types:(NSDictionary *)types canvasSize:(NSSize)canvasSize;
- (NSView *)view;
- (int)importMode;
- (BOOL)isNeedToAddToLibrary;
- (void)setImportMode:(int)mode;                 // radioButtonsDidPressed: for a tag
- (void)selectTypeAtIndex:(NSInteger)index;      // popup item 0 = all types, 1 = the separator, then the sorted names
- (void)openPanelSelectionDidChangeToURL:(NSURL *)url;
- (NSImage *)previewImage;                       // the picture placed on a white canvas for the current mode
- (NSDictionary *)outputOptions;                 // importMode, previewFlag, addToLibrary
// The placement itself: where a picture of imageSize lands on the canvas for a mode (repeat gives the first tile).
+ (NSRect)destinationForImageSize:(NSSize)imageSize canvasSize:(NSSize)canvas mode:(int)mode;
@end
