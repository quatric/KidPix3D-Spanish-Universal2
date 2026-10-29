// The sixteen screen transitions of the engine's tool table and the Slide Show's further seventeen, as pixel operations on a snapshot, shared by the canvas (clearing the picture) and
// the Slide Show player (taking one slide away from over the next).
#import <Foundation/Foundation.h>

// Screen transitions that clear the picture (the engine's tool table 122 to 137 names sixteen).
typedef NS_ENUM(NSInteger, KPTransition) {
    KPTransitionFade, KPTransitionWipeRight, KPTransitionClockFace, KPTransitionIrisHeart, KPTransitionIrisStar,
    KPTransitionWindmill, KPTransitionSquareSpiral, KPTransitionWaterfall, KPTransitionVanish, KPTransitionMarchingAnts, KPTransitionFirecracker, KPTransitionPageTear,
    KPTransitionEngulf, KPTransitionImplode, KPTransitionExplode, KPTransitionKaleidoscope,
    // the Slide Show's transition list (GFXTransitions.MHK's STRL 7500) names thirteen more; their names here are the cfg's sound sections
    KPTransitionBarnDoor, KPTransitionIrisCircle, KPTransitionIrisBox, KPTransitionJaws, KPTransitionLawnMower, KPTransitionOpenSesame,
    KPTransitionPush, KPTransitionSlideDown, KPTransitionSlideLeft, KPTransitionSlideRight, KPTransitionSlideUp, KPTransitionSpotLight,
    KPTransitionWipeAcross, KPTransitionWipeDown, KPTransitionWipeUp, KPTransitionWiper, KPTransitionZoom,
    KPTransitionCount
};
// The name of a transition, as the tool table of the engine spells it.
NSString *KPTransitionName(KPTransition kind);

// Shows `snapshot` (w x h pixels of 4 bytes, rowBytes apart, premultiplied RGBA) at progress t (0...1) of the transition into `out`:
// pixels the transition has cleared are 0 (transparent), and the others (or, for Fade, all of them scaled) are the snapshot's.
// t <= 0 copies the snapshot; t >= 1 leaves nothing visible.
void KPTransitionApply(KPTransition kind, double t, const uint8_t *snapshot, uint8_t *out, long w, long h, size_t rowBytes);
