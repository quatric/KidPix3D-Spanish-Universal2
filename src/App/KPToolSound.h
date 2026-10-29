// The sounds a tool makes while it paints: the [XxxSnd] sections of KPD3.cfg (startSoundID, loopSoundID, stopSoundID, directionNorth /
// South / East / West, continuous) name tWAV resources of Data/Tools/WackyBrushSounds.MHK. The engine's own sound calls were only read
// for the cut tools (the direction sounds start from the pointer's movement) so the rest is the shell's reading: the start sound at the
// press; with `continuous` on the loop sound repeats until the release, otherwise a stroke that has moved far enough in a direction
// plays that direction's sound (the loop sound once when that direction has none); the stop sound at the release.
#import <Foundation/Foundation.h>
#import "KPCanvasView.h"

@interface KPToolSound : NSObject
// `path` is the app's Resources folder (KP3D_RESOURCES): en.lproj/KPD3.cfg and en.lproj/Data/Tools/WackyBrushSounds.MHK.
- (id)initWithResourcesPath:(NSString *)path;
// What plays a sound: the id, whether it repeats. The default plays through KPSoundPlayer from the archive; a test replaces it.
@property (nonatomic, copy) void (^play)(uint16_t soundID, BOOL loop);
@property (nonatomic, copy) void (^stopLoop)(void);
// The cfg section of a tool's sounds ("GarlandSnd"), nil for a tool that has none. `custom` is the custom brush number (1 to 16).
+ (NSString *)sectionForTool:(KPTool)tool custom:(int)custom;
- (BOOL)beginSection:(NSString *)section;      // the press: NO when the section does not exist (nothing plays)
- (void)moveByX:(double)dx y:(double)dy;       // pointer movement in bitmap pixels, y down
- (void)end;                                    // the release
@property (nonatomic, readonly) BOOL active;
@end
