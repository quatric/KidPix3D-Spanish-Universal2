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

static int Compat(uint32_t a, uint32_t b) { return a == 0 || b == 0 || a == b; }

int RAudioFormatMatches(const RAudioFormat *a, const RAudioFormat *b)
{
    if (a->rate != 0.0 && b->rate != 0.0 && (a->rate != b->rate || a->rate != a->rate || b->rate != b->rate)) return 0;
    if (!Compat(a->formatID, b->formatID)) return 0;
    uint32_t fa = a->flags, fb = b->flags;
    if (a->formatID != 0 && b->formatID != 0 && fa != 0 && fb != 0) {
        if (a->formatID == 0x6c70636d) {
            uint32_t x = fa & 0x7fffffff, y = fb & 0x7fffffff;
            if (x & y & 8) { x = fa & 0x7fffffef; y = fb & 0x7fffffef; }
            if (x & y & 1) { x &= 0xfffffffb; y &= 0xfffffffb; }
            fa = x;
            if (a->bitsPerChannel < 9 && (x & 8)) fa = x & 0xfffffffd;
            fb = y;
            if (b->bitsPerChannel < 9 && (y & 8)) fb = y & 0xfffffffd;
            if (a->channels < 2 && b->channels < 2) { fa &= 0xffffffdf; fb &= 0xffffffdf; }
        }
        if (fa != fb) return 0;
    }
    return Compat(a->bytesPerPacket, b->bytesPerPacket) && Compat(a->framesPerPacket, b->framesPerPacket) && Compat(a->bytesPerFrame, b->bytesPerFrame)
        && Compat(a->channels, b->channels) && Compat(a->bitsPerChannel, b->bitsPerChannel);
}

static int Gcd(int a, int b) { while (b) { int t = a % b; a = b; b = t; } return a; }

void RRotateWords(uint32_t *first, uint32_t *middle, uint32_t *last)
{
    if (middle == first || last == middle) return;
    int n = (int)(last - first), k = (int)(middle - first), l = n - k;
    if (k == l) { for (uint32_t *p = middle; first != middle; first++, p++) { uint32_t t = *first; *first = *p; *p = t; } return; }
    int d = Gcd(n, k);
    uint32_t *a = first, *edge = first + l;
    for (int c = 0; c < d; c++) {
        uint32_t v = *a, *p = a;
        if (k < l) {
            for (int i = 0; i < l / d; i++) {
                uint32_t *q = p;
                if (edge < p) { q = p - l; *p = *q; }
                p = q + k;
                *q = *p;
            }
        } else {
            for (int i = 0; i < k / d - 1; i++) {
                uint32_t *q = p;
                if (p < last - k) { q = p + k; *p = *q; }
                p = q - l;
                *q = *p;
            }
        }
        *p = v;
        a++; edge++;
    }
}

void RCopyRows(uint8_t *dst, const uint8_t *src, int dstStride, int srcStride, unsigned width, int rows)
{
    for (; rows > 0; rows--) {
        for (unsigned i = 0; i < width; i++) dst[i] = src[i];
        dst += dstStride;
        src += srcStride;
    }
}

uint32_t RMediaResourceType(uint32_t t, int masked)
{
    switch (t) {
    case 0x41494643: case 0x41494646: case 0x41552020: case 0x43444441: case 0x414c4157: case 0x4d344120: case 0x4d344220: case 0x4d345020:
    case 0x4d504733: case 0x4d703320: case 0x524d4150: case 0x534e4420: case 0x554c4157: case 0x57415645:
        return 0x74574156;
    case 0x4d6f6f56: case 0x6d706567: case 0x6d706734:
        return 0x744d4f56;
    case 0x5357464c:
        return 0x74535746;
    case 0x2e534749: case 0x424d5066: case 0x47494666: case 0x4a504547: case 0x50494354: case 0x50444620: case 0x50534420: case 0x504e4766:
    case 0x54494646: case 0x54504943:
        return masked == 1 ? 0x744d424d : 0x74424d50;
    }
    return 0x6e547970;
}

int RJpegReadFrame(const uint8_t *seg, int skip, unsigned *width, unsigned *height, unsigned *depth, unsigned *next)
{
    unsigned len = (unsigned)(seg[0] << 8 | seg[1]);
    if (skip) { *next = len; return 0; }
    unsigned h = (unsigned)(seg[3] << 8 | seg[4]), w = (unsigned)(seg[5] << 8 | seg[6]);
    *next = len;
    if (w == 0 || h == 0) return 0;
    uint8_t comps = seg[7];
    *width = w; *height = h;
    if (comps == 3 || comps == 4) *depth = 0x20;
    else if (comps == 1) *depth = 0x28;
    else return -50;
    return 0;
}

int RFftButterflies(double *data, unsigned n, double *const *twiddle, unsigned stages)
{
    unsigned half = 1;
    for (unsigned s = 1; s <= stages; s++) {
        for (unsigned j = 0; j != half; j++) {
            double wr = twiddle[s][2 * j], wi = twiddle[s][2 * j + 1];
            for (unsigned i = j; i < n; i += half * 2) {
                double *lo = data + 2 * i, *hi = data + 2 * (i + half);
                double tr = wr * hi[0] - hi[1] * wi, ti = hi[0] * wi + hi[1] * wr;
                hi[0] = lo[0] - tr; hi[1] = lo[1] - ti;
                lo[0] = tr + lo[0]; lo[1] = ti + lo[1];
            }
        }
        half *= 2;
    }
    return 0;
}

int RBitRead(RBitReader *r, uint32_t *value, unsigned n)
{
    if (r->status) return r->status;
    const uint8_t *p = r->cur;
    if (p - r->start == r->size) { r->status = 1; return 1; }
    if (r->start + r->size < p + ((int)(r->bit + 7 + n) >> 3)) { r->status = 2; return 2; }
    uint32_t v = 0;
    if (n != 0) {
        for (;;) {
            if (r->cached != p) { r->cached = p; r->cache = *p; }
            uint8_t b = r->bit, mask = (uint8_t)(0xff >> (b & 31)), room = (uint8_t)(8 - b);
            if (n < room) {
                v |= (uint32_t)(r->cache & mask) >> ((room - n) & 31);
                r->bit = (uint8_t)(b + n);
                break;
            }
            v |= (uint32_t)(r->cache & mask) << ((n - room) & 31);
            n -= room;
            r->cur++;
            r->bit = 0;
            if (n == 0) break;
            p = r->cur;
        }
        *value = v;
        return r->status;
    }
    return r->status;
}

void RDragBoxFor(RDragBox *b, short ax, short ay, short maxW, short maxH, short x, short y)
{
    int dx = x - ax, dy = y - ay;
    int tooWide = maxW <= (dx < 0 ? -dx : dx);
    int near = (dy < 0 ? -dy : dy) < maxH;
    if (x < ax) {
        if (!tooWide) x = (short)(ax - maxW);
        b->left = x; b->right = ax;
    } else {
        b->right = tooWide ? x : (short)(maxW + ax);
        b->left = ax;
    }
    if (y < ay) {
        if (near) y = (short)(ay - maxH);
        b->top = y; b->bottom = ay;
    } else {
        if (near) y = (short)(maxH + ay);
        b->bottom = y; b->top = ay;
    }
}

void RExpandBits(uint8_t *dst, const uint32_t *mask, int dstStride, int maskStride, int width, int rows, int skip, uint8_t value)
{
    for (int r = 0; r < rows; r++) {
        const uint32_t *row = (const uint32_t *)((const uint8_t *)mask + (long)r * maskStride);
        for (int x = 0; x < width; x++) {
            int i = x + skip;
            if ((row[i >> 5] >> (31 - (i & 31))) & 1) dst[(long)r * dstStride + x] = value;
        }
    }
}

void RDefaultAudioFormat(RAudioFormat *f)
{
    f->rate = 44100.0; f->formatID = 0x6c70636d; f->flags = 0x29; f->bytesPerPacket = 4; f->framesPerPacket = 1; f->bytesPerFrame = 4; f->channels = 2; f->bitsPerChannel = 0x20;
}
