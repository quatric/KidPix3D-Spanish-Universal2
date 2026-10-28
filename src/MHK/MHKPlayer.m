#import "MHKPlayer.h"
#import "MHKImage.h"
#import <Foundation/Foundation.h>

struct MHKPlayer {
    MHKScript *script;
    CGImageRef *cels;
    size_t celCount;
    int16_t *hotX, *hotY; // per cel, from the 'REGS' resources
    uint32_t *frameStarts; // index into script->commands of each frame's first command
    uint32_t frameCount;
    uint32_t tempo;
};

static int16_t signedWord(const uint8_t *p) { return (int16_t)(p[0] << 8 | p[1]); }

// The hot spots of a cel set are the 'REGS' resource with the set's id (x of
// each cel) and the one after it (y of each cel); sets without them use 0, 0.
static void loadRegistration(MHKArchive *archive, uint16_t set, MHKPlayer *p)
{
    uint32_t tag = MHK_TYPE('R', 'E', 'G', 'S');
    size_t length;
    const uint8_t *xs = MHKArchiveResourceData(archive, tag, set, &length);
    for (size_t i = 0; xs && i < p->celCount && i * 2 + 1 < length; i++)
        p->hotX[i] = signedWord(xs + i * 2);
    const uint8_t *ys = MHKArchiveResourceData(archive, tag, set + 1, &length);
    for (size_t i = 0; ys && i < p->celCount && i * 2 + 1 < length; i++)
        p->hotY[i] = signedWord(ys + i * 2);
}

MHKPlayer *MHKPlayerCreate(MHKArchive *archive, uint16_t scriptID)
{
    size_t length;
    const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'S', 'C', 'R'), scriptID, &length);
    MHKScript *script = data ? MHKScriptCreate(data, length) : NULL;
    if (!script)
        return NULL;
    size_t setLength;
    const uint8_t *set = MHKArchiveResourceData(archive, MHK_TYPE('t', 'B', 'M', 'H'), script->celSet, &setLength);
    if (!set || setLength < 8) {
        MHKScriptFree(script);
        return NULL;
    }
    MHKPlayer *p = calloc(1, sizeof(*p));
    p->script = script;
    p->celCount = (size_t)(set[0] << 8 | set[1]);
    p->cels = calloc(p->celCount + 1, sizeof(CGImageRef));
    p->hotX = calloc(p->celCount + 1, sizeof(int16_t));
    p->hotY = calloc(p->celCount + 1, sizeof(int16_t));
    size_t paletteLength;
    const uint8_t *paletteData = MHKArchiveResourceData(archive, MHK_TYPE('t', 'P', 'A', 'L'), script->celSet, &paletteLength);
    uint8_t palette[768];
    if (paletteData)
        MHKPaletteExpand(paletteData, paletteLength, palette);
    MHKImageCreateCels(set, setLength, paletteData ? palette : NULL, p->cels, p->celCount);
    loadRegistration(archive, script->celSet, p);
    p->frameStarts = calloc(script->commandCount + 1, sizeof(uint32_t));
    uint32_t start = 0;
    for (uint32_t i = 0; i < script->commandCount; i++) {
        if (script->commands[i].op == MHKScriptCommandFrame) {
            p->frameStarts[p->frameCount++] = start;
            start = i + 1;
        } else if (script->commands[i].op == 4 && script->commands[i].itemCount)
            p->tempo = script->args[script->commands[i].firstItem];
    }
    p->frameStarts[p->frameCount] = script->commandCount;
    return p;
}

void MHKPlayerFree(MHKPlayer *p)
{
    if (!p)
        return;
    for (size_t i = 0; i < p->celCount; i++)
        CGImageRelease(p->cels[i]);
    free(p->cels);
    free(p->hotX);
    free(p->hotY);
    free(p->frameStarts);
    MHKScriptFree(p->script);
    free(p);
}

CGSize MHKPlayerSize(const MHKPlayer *p)
{
    return CGSizeMake(p->script->right - p->script->left, p->script->bottom - p->script->top);
}

uint32_t MHKPlayerFrameCount(const MHKPlayer *p)
{
    return p->frameCount;
}

uint32_t MHKPlayerTempo(const MHKPlayer *p)
{
    return p->tempo;
}

// The context has its origin at the lower left; the script's rectangle has its
// origin at the top left, so y is flipped.
void MHKPlayerDrawFrame(const MHKPlayer *p, uint32_t index, CGContextRef context)
{
    if (index >= p->frameCount)
        return;
    CGSize size = MHKPlayerSize(p);
    for (uint32_t c = p->frameStarts[index]; c < p->frameStarts[index + 1]; c++) {
        const MHKScriptCommand *command = &p->script->commands[c];
        if (command->op != MHKScriptCommandCels)
            continue;
        for (uint32_t k = 0; k < command->itemCount; k++) {
            const MHKScriptCel *ref = &p->script->cels[command->firstItem + k];
            if (ref->cel < 1 || ref->cel > p->celCount || !p->cels[ref->cel - 1])
                continue;
            CGImageRef image = p->cels[ref->cel - 1];
            CGFloat w = (CGFloat)CGImageGetWidth(image), h = (CGFloat)CGImageGetHeight(image);
            CGFloat left = ref->x - p->hotX[ref->cel - 1];
            CGFloat top = ref->y - p->hotY[ref->cel - 1];
            CGContextDrawImage(context, CGRectMake(left, size.height - top - h, w, h), image);
        }
    }
}
