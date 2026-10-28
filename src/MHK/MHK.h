// Reader for Mohawk (MHWK/RSRC) archives, the container of Kid Pix's .MHK and
// .klb files. All values in the files are big endian.
#ifndef MHK_h
#define MHK_h

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct MHKArchive MHKArchive;

// Opens an archive by mapping the file. Returns NULL if the file is missing
// or is not a Mohawk archive.
MHKArchive *MHKArchiveOpen(const char *path);
// Wraps a buffer the caller keeps alive for the life of the archive.
MHKArchive *MHKArchiveOpenData(const void *data, size_t length);
void MHKArchiveClose(MHKArchive *archive);

// Resource types are four-character codes (such as 'tBMP'), first character
// in the most significant byte.
uint32_t MHKArchiveTypeCount(const MHKArchive *archive);
uint32_t MHKArchiveTypeAtIndex(const MHKArchive *archive, uint32_t index);
uint32_t MHKArchiveResourceCount(const MHKArchive *archive, uint32_t type);
// Ids are copied into ids (up to capacity); the number of ids is returned.
uint32_t MHKArchiveResourceIDs(const MHKArchive *archive, uint32_t type, uint16_t *ids, uint32_t capacity);
// Points into the archive's data; NULL if there is no such resource.
const uint8_t *MHKArchiveResourceData(const MHKArchive *archive, uint32_t type, uint16_t resourceID, size_t *length);
// The resource's name, or NULL when it has none.
const char *MHKArchiveResourceName(const MHKArchive *archive, uint32_t type, uint16_t resourceID);

#define MHK_TYPE(a, b, c, d) (((uint32_t)(a) << 24) | ((uint32_t)(b) << 16) | ((uint32_t)(c) << 8) | (uint32_t)(d))

#ifdef __cplusplus
}
#endif

#endif
