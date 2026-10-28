// Decodes Kid Pix bitmap resources ('tBMP', 'tTHM', and the cels of 'tBMH')
// into CGImages.
#import <CoreGraphics/CoreGraphics.h>

#ifdef __cplusplus
extern "C" {
#endif

// The data is u16 width, u16 height, u16 bytes per row, u16 format. The low
// three bits of the format are the depth (2: 8-bit indexed, 3: 16-bit x555,
// 5: 32-bit ARGB; 4 and JPEG-packed 5 only occur as JPEG) and bits 8-11 the
// packing (0: none, 3: zlib, 15: JPEG). palette is 256 RGB triples for
// indexed bitmaps and may be NULL (a grey ramp is used). Returns NULL for an
// unsupported or damaged bitmap; the caller releases the image.
CGImageRef MHKImageCreate(const uint8_t *data, size_t length, const uint8_t *palette);

// Decodes the cels of a 'tBMH' resource: u16 count, u16, u16, u16 format, then
// count u32 offsets from the start of the data to each cel's bitmap (all after
// the 8 bytes is u32 size, u32 length and a zlib stream when the format has
// packing 3). Fills out with up to capacity images (NULL for a cel that does
// not decode) and returns the cel count; the caller releases each image.
size_t MHKImageCreateCels(const uint8_t *data, size_t length, const uint8_t *palette, CGImageRef *out, size_t capacity);

// Expands a 'tPAL' resource (u16 first index, u16 count, then count (r, g, b,
// 0) entries) into 256 RGB triples; indexes it leaves out are white for 0 and
// black otherwise.
void MHKPaletteExpand(const uint8_t *data, size_t length, uint8_t out[768]);

#ifdef __cplusplus
}
#endif
