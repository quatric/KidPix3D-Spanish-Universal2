#ifndef RGLYPHWALK_H
#define RGLYPHWALK_H
#include <stdint.h>

/* The table descriptor FUN_001d5b85 walks (a big endian font-like file in memory):
   data/size is the file, groups the 8-byte group records (BE32 tag, BE16 offset of the
   entry list, BE16 offset of the extra list), nGroups their count, locs the 10-byte
   location records (indexed from 1), nLocs their count, and baseA/limitA/baseB are the
   three offsets the walker adds or compares against. */
typedef struct RGlyphTable {
    const uint8_t *data;
    uint32_t size;
    const uint8_t *groups;
    uint16_t nGroups;
    uint32_t addExtra;   /* param_1[4] */
    uint32_t extraLimit; /* param_1[5] */
    const uint8_t *locs; /* param_1[6] */
    uint16_t nLocs;      /* param_1[7] */
    uint32_t addLoc;     /* param_1[8] */
} RGlyphTable;

/* FUN_001d5b85: calls `cb(ctx, rec)` for every entry of every group (rec = tag, id, extra
   offset, location offset, location length/flags).  A non-zero callback result ends the walk
   with 0.  Returns 0 when all groups were walked, 2 on a malformed table. */
typedef int (*RGlyphCallback)(void *ctx, const uint32_t rec[5]);
int RGlyphWalk(const RGlyphTable *t, RGlyphCallback cb, void *ctx);
#endif
