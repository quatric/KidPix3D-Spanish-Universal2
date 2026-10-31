#ifndef RDUP_H
#define RDUP_H
#include <stdint.h>
#include <stddef.h>
#include "RLeaf5.h"

/* Functions that the binary repeats once per template instance; the table in RDupTable.c lists the copies of each kind. */
enum {
    RDUP_VEC4_PUSH = 1,    /* std::vector<4 byte>::push_back, e.g. FUN_00182992: RVec4Push */
    RDUP_TREE_ERASE,       /* std::_Rb_tree::_M_erase, e.g. FUN_0021274e: RTreeErase */
    RDUP_PEN_SIZE_1,       /* pen size from the tool's size field with default 1, e.g. FUN_0012bccc: RPenSize(v, 1) */
    RDUP_PEN_SIZE_5,       /* the same with default 5, e.g. FUN_001241a8: RPenSize(v, 5) */
    RDUP_FIELD4,           /* returns the word at +4 of an object, e.g. FUN_001aeffe: RField4 */
    RDUP_ADD16,            /* returns the object address + 0x10, e.g. FUN_0020555a: RAdd16 */
    RDUP_NODE_ASSIGN,      /* allocates a list node and stores a value at +8, e.g. FUN_001d76aa: RNodeAssign */
    RDUP_MAP_INIT          /* std::map header initialisation, e.g. FUN_002028a2: RMapInit */
};
typedef struct RDupEntry { uint32_t function; int kind; } RDupEntry;
extern const RDupEntry kRDupTable[];
extern const unsigned kRDupCount;

/* The tree node of std::_Rb_tree: colour/parent words, left (+8), right (+0xc). */
typedef struct RTreeNode { uint32_t color; struct RTreeNode *parent, *left, *right; } RTreeNode;
/* FUN_0021274e: frees the subtree under `node`: right subtree recursively, left one by looping, `freeNode` on each. */
void RTreeErase(RTreeNode *node, void (*freeNode)(RTreeNode *n));
/* FUN_001aeffe: the word at +4. */
uint32_t RField4(const uint32_t *obj);
/* FUN_0020555a: obj + 0x10. */
uint8_t *RAdd16(uint8_t *obj);
/* FUN_001d76aa: when the node was allocated (allocation result != -8 in the original, i.e. non-NULL here) stores `value` at +8; returns the node. */
uint32_t *RNodeAssign(uint32_t *node, uint32_t value);
/* FUN_002028a2: an empty std::map header: size 0, root 0, leftmost and rightmost point at the header itself. */
typedef struct RMapHeader { uint32_t pad[1]; uint32_t root; uint32_t size0; void *leftmost, *rightmost; uint32_t aux; } RMapHeader;
void RMapInit(RMapHeader *m);
#endif
