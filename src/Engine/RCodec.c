#include "RCodec.h"
#include <string.h>

int RLzssDecode(uint8_t *out, const uint8_t *in, uint32_t size, int swapped)
{
    uint8_t ring[1024];
    memset(ring, 0, sizeof ring);
    uint32_t n = 0;
    unsigned flags = 0;
#define PUT(b) do { uint8_t v_ = (b); out[n] = v_; ring[n & 0x3ff] = v_; n++; } while (0)
    while (n < size) {
        flags >>= 1;
        if ((flags & 0x100) == 0) {
            unsigned f = *in++;
            while ((flags = f | 0xff00) == 0xffff) {                 // eight literals in a row
                if (size < n + 8) goto literal;
                if (swapped) { for (int g = 0; g < 2; g++) { PUT(in[g * 4 + 3]); PUT(in[g * 4 + 2]); PUT(in[g * 4 + 1]); PUT(in[g * 4]); } }
                else for (int k = 0; k < 8; k++) PUT(in[k]);
                f = in[8];
                in += 9;
                if (n >= size) return 0;
            }
        }
        if (flags & 1) {
        literal:
            PUT(*in++);
            continue;
        }
        {
            unsigned w = swapped ? (unsigned)(in[0] << 8 | in[1]) : (unsigned)(in[0] | in[1] << 8);
            in += 2;
            unsigned len = (w >> 10) + 3, pos = (w + 0x42) & 0x3ff;
            if (n + len > size) len = size - n;
            for (unsigned k = 0; k < len; k++) { PUT(ring[pos]); pos = (pos + 1) & 0x3ff; }
        }
    }
#undef PUT
    return 0;
}

uint32_t RSoundDescriptionFromFormat(const RAudioFormat *f, uint32_t out[7])
{
    uint32_t bits = f->bitsPerChannel, fl = f->flags;
    uint16_t *half = (uint16_t *)out;            // half[4] channels, half[5] sample size
    double r = f->rate;
    r = r >= 4294967295.0 ? 4294967295.0 : r;
    r = r <= 0.0 ? 0.0 : r;
    out[0] = 0;
    half[5] = (uint16_t)bits;
    half[4] = (uint16_t)f->channels;
    out[3] = (uint32_t)r << 16;
    out[4] = out[5] = out[6] = 0;
    if (f->formatID != 0x6c70636d) { out[1] = f->formatID; out[0] = fl; return 0; }
    uint32_t code = 0;
    if (bits == 0x18) {
        if (!(fl & 4)) return 0;
        out[1] = 0x696e3234; half[5] = 0x10; return 0;
    }
    if (bits == 8 || bits == 0x10) {
        if (fl & 4) code = (!(fl & 2) ? 0xfef80801u : 0) + 0x74776f73;
        else if (bits == 8 && (fl & 2)) code = 0x72617720;
        else if (bits == 8 && fl != 0) code = 0;      // the binary leaves the code 0 here
        else code = 0x4e4f4e45;
        out[1] = code;
    } else if (bits == 0x20) {
        if (fl & 4) { out[1] = (!(fl & 2) ? 0xc8c53b37u : 0) + 0x696e3332; half[5] = 0x10; return 0; }
        if (!(fl & 1)) return 0;
        out[1] = 0x666c3332; half[5] = 0x10; return 0;
    } else if (bits == 0x40) {
        if (!(fl & 1)) return 0;
        out[1] = 0x666c3634; half[5] = 0x10; return 0;
    } else {
        switch (fl) {
        case 0: case 8: case 0x10: out[1] = 0x32336e69; break;
        default: return 0xffffd58c;
        case 2: case 10: case 0x12: out[1] = 0x696e3332; break;
        case 3: case 0xb: case 0x13: out[1] = 0x666c3332; half[5] = 0x10; return 0;
        case 4: case 0xc: case 0x14: out[1] = 0x736f7774; break;
        case 6: case 0xe: case 0x16: out[1] = 0x74776f73; break;
        }
    }
    half[5] = (uint16_t)(bits < 0x11 ? bits : 0x10);
    return 0;
}
