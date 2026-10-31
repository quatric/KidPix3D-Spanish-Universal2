#ifndef RVM_H
#define RVM_H
#include <stdint.h>
#include "RLeaf70.h"

/* A small operation table for decompiled functions made only of field and global stores, null and compare tests (with else branches), calls (named or through a vtable slot) and returns over their parameters, up to eight temporaries and fixed-address globals. tools/gen_vm_ports.py translates the functions into rows of kRVmPorts; RVmRun interprets one.
   Operand kinds: 0 immediate x; 1 parameter x; 2 field of parameter x at byte offset y; 3 global word at address x; 4 symbol address x; 5 pointer symbol: word at x (twice when w is 1) plus y; 6 address of parameter x plus y; 7 temporary x; 8 none; 9 field of temporary x at offset y; 10 address of temporary x plus y.
   A field width w is 1, 2 or 4 bytes, plus 16 when the type is signed. */
typedef struct RVmArg { int kind; uint32_t x; uint32_t y; int w; } RVmArg;
enum { RVM_STORE = 0, RVM_IF = 1, RVM_ELSE = 2, RVM_CALL = 3, RVM_VCALL = 4, RVM_RET = 5 };
enum { RVM_NE = 0, RVM_EQ = 1, RVM_LT = 2, RVM_LE = 3, RVM_GT = 4, RVM_GE = 5 };
typedef struct RVmOp {
    int op;
    RVmArg a, b;
    RVmArg args[6];
    int nargs;
    int dst;           /* temporary receiving a call result, or -1 */
    const char *name;  /* callee of RVM_CALL */
    uint32_t slot;     /* vtable byte offset of RVM_VCALL (args[0] is the receiver) */
    int skip;          /* ops skipped when an IF is false or an ELSE is reached */
    int cmp;
} RVmOp;
typedef struct RVmPort { uint32_t address; int nops; const RVmOp *ops; int nparams; } RVmPort;
extern const RVmPort kRVmPorts[];
extern const unsigned kRVmPortCount;

/* A callee: name is the decompiled symbol (NULL for a virtual call, whose slot byte offset is given). */
typedef uint32_t (*RVmCall)(void *ctx, const char *name, uint32_t slot, const uint32_t *args, int nargs);
/* Runs one port on the guest memory with the given parameter words and returns its result. */
uint32_t RVmRun(const RGuest70 *g, const RVmPort *port, const uint32_t *params, RVmCall call, void *ctx);
const RVmPort *RVmFind(uint32_t address);
#endif
