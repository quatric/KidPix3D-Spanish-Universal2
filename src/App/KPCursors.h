// The original's cursors: the tCUR resources of Data/General.MHK. The colour ones start with "IC", a hot spot (x, y as big endian shorts at
// +2 and +4) and 32 x 32 ARGB pixels from +28 (4124 bytes); the four 8232 byte ones (the chalks, markers and pencil) hold a 32 x 32 white
// silhouette at +32 and the coloured picture on a green key at +4136, each after an 8 byte record of its size. The 1 bit ones (466 to 546 bytes) are not read.
#import <Cocoa/Cocoa.h>

@interface KPCursors : NSObject
// nil when the archive, the resource or its format is missing.
+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources;
// The same with the cyan parts of the art (the brushes' and the mixer's own colour) taking `color` (nil: as drawn).
+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources color:(NSColor *)color;
// The cursor the original shows for a tool of the shell's tool strip (by its label), nil without resources.
+ (NSCursor *)cursorForToolNamed:(NSString *)name resourcesPath:(NSString *)resources;
+ (NSCursor *)cursorForToolNamed:(NSString *)name resourcesPath:(NSString *)resources color:(NSColor *)color;
+ (int)cursorIDForToolNamed:(NSString *)name;
@end
