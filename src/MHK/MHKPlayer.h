// Plays a Kid Pix animation script: the frames of a 'tSCR' drawn from the
// cels of its 'tBMH' set.
#import <CoreGraphics/CoreGraphics.h>
#import "MHK.h"
#import "MHKScript.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct MHKPlayer MHKPlayer;

// Loads script scriptID and its cel set. Returns NULL if either is missing.
MHKPlayer *MHKPlayerCreate(MHKArchive *archive, uint16_t scriptID);
void MHKPlayerFree(MHKPlayer *player);
// Size of the script's rectangle, the canvas every frame is drawn into.
CGSize MHKPlayerSize(const MHKPlayer *player);
// Where the script's rectangle sits on the stage (its left and top), from the stage's top left.
CGPoint MHKPlayerOrigin(const MHKPlayer *player);
uint32_t MHKPlayerFrameCount(const MHKPlayer *player);
// Ticks per second the script asks for (from its tempo op), or 0 when it has none.
uint32_t MHKPlayerTempo(const MHKPlayer *player);
// The script's first sound op (3): 1 and the frame it starts in and its argument (the sound's id is the argument + 1000 in Splash.MHK), else 0.
int MHKPlayerSoundCue(const MHKPlayer *player, uint32_t *frame, uint32_t *arg);
// Draws frame index (0 based) with its cels placed by their hot spots.
void MHKPlayerDrawFrameAt(const MHKPlayer *player, uint32_t index, CGContextRef context, CGFloat dx, CGFloat dy, CGFloat height);
// Only the first cel of each cel command: where a script pairs every picture with a colour mask (the brush icons of Tp.MHK), the picture alone.
void MHKPlayerDrawFrameBase(const MHKPlayer *player, uint32_t index, CGContextRef context, CGFloat height);   // height: that of the context
// The rest of each cel command (the colour masks of such a script): where the colour goes.
void MHKPlayerDrawFrameMask(const MHKPlayer *player, uint32_t index, CGContextRef context, CGFloat height);
CGRect MHKPlayerContentBounds(const MHKPlayer *player, uint32_t index);
void MHKPlayerDrawFrame(const MHKPlayer *player, uint32_t index, CGContextRef context);

#ifdef __cplusplus
}
#endif
