#import <Foundation/Foundation.h>
#import "../src/MHK/MHK.h"
#import "../src/MHK/MHKImage.h"
#import "../src/MHK/MHKScript.h"
// For each archive: scripts (count, command and cel totals), sounds (count,
// sample total, FNV of samples) and cel sets (sets, cels, decoded cels).
static uint64_t fnv(uint64_t h, const void *p, size_t n) { const uint8_t *b = p; for (size_t i = 0; i < n; i++) h = (h ^ b[i]) * 1099511628211ULL; return h; }
int main(int argc, char **argv)
{
    @autoreleasepool {
        unsigned long scripts = 0, commands = 0, celRefs = 0, sounds = 0, samples = 0, sets = 0, cels = 0, decoded = 0; uint64_t sh = 1469598103934665603ULL, ph = sh;
        for (int i = 1; i < argc; i++) {
            MHKArchive *a = MHKArchiveOpen(argv[i]);
            if (!a) continue;
            uint16_t ids[8192];
            uint32_t n = MHKArchiveResourceIDs(a, MHK_TYPE('t','S','C','R'), ids, 8192);
            for (uint32_t k = 0; k < n; k++) {
                size_t len; const uint8_t *d = MHKArchiveResourceData(a, MHK_TYPE('t','S','C','R'), ids[k], &len);
                MHKScript *s = d ? MHKScriptCreate(d, len) : NULL;
                if (!s) continue;
                scripts++; commands += s->commandCount;
                for (uint32_t c = 0; c < s->commandCount; c++) if (s->commands[c].op == MHKScriptCommandCels) celRefs += s->commands[c].itemCount;
                sh = fnv(sh, s->cels, 0);
                for (uint32_t c = 0; c < s->commandCount; c++) { uint32_t v = s->commands[c].op; sh = fnv(sh, &v, 4); }
                MHKScriptFree(s);
            }
            n = MHKArchiveResourceIDs(a, MHK_TYPE('t','W','A','V'), ids, 8192);
            for (uint32_t k = 0; k < n; k++) {
                size_t len; const uint8_t *d = MHKArchiveResourceData(a, MHK_TYPE('t','W','A','V'), ids[k], &len);
                int16_t *pcm; unsigned rate;
                size_t c = d ? MHKSoundDecode(d, len, &pcm, &rate) : 0;
                if (!c) continue;
                sounds++; samples += c; ph = fnv(ph, pcm, c * 2); free(pcm);
            }
            n = MHKArchiveResourceIDs(a, MHK_TYPE('t','B','M','H'), ids, 8192);
            for (uint32_t k = 0; k < n; k++) {
                size_t len; const uint8_t *d = MHKArchiveResourceData(a, MHK_TYPE('t','B','M','H'), ids[k], &len);
                if (!d) continue;
                size_t plen; const uint8_t *pd = MHKArchiveResourceData(a, MHK_TYPE('t','P','A','L'), ids[k], &plen);
                uint8_t pal[768]; if (pd) MHKPaletteExpand(pd, plen, pal);
                CGImageRef images[512];
                size_t c = MHKImageCreateCels(d, len, pd ? pal : NULL, images, 512);
                sets++; cels += c;
                for (size_t j = 0; j < c && j < 512; j++) if (images[j]) { decoded++; CGImageRelease(images[j]); }
            }
            MHKArchiveClose(a);
        }
        printf("scripts %lu commands %lu celrefs %lu hash %016llx\nsounds %lu samples %lu hash %016llx\ncelsets %lu cels %lu decoded %lu\n", scripts, commands, celRefs, sh, sounds, samples, ph, sets, cels, decoded);
        return 0;
    }
}
