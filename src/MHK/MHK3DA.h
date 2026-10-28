// t3DA resources: a 3D toon as pre-rendered sprite frames. Big-endian layout:
//   u32 0, u32 box width, u32 box height, u32 frameCount, u32 flags, u16 picture width, u16 picture
//   height, u32 more flags,
//   frameCount u32 offsets, then per frame a 52 byte header followed by two PNG
//   pictures (the second one is the same frame as seen for the other eye of the animation,
//   each preceded by its own u32 length and a 32 byte header).
#ifndef MHK3DA_H
#define MHK3DA_H
#include <CoreGraphics/CoreGraphics.h>
#include <stddef.h>
#include <stdint.h>

typedef struct MHK3DA MHK3DA;

// NULL when data is not a t3DA resource. The data must stay valid while the object lives.
MHK3DA *MHK3DACreate(const uint8_t *data, size_t length);
void MHK3DAFree(MHK3DA *toon);
size_t MHK3DAFrameCount(const MHK3DA *toon);
size_t MHK3DAPictureCount(const MHK3DA *toon); // pictures per frame
void MHK3DASize(const MHK3DA *toon, size_t *width, size_t *height);
// The picture of a frame as a CGImage (RGBA, straight alpha), or NULL.
CGImageRef MHK3DACreateImage(const MHK3DA *toon, size_t frame, size_t picture);
#endif
