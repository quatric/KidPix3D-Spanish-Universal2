#import "MHKImage.h"
#import <ImageIO/ImageIO.h>
#import <Foundation/Foundation.h>
#include <zlib.h>

static uint16_t be16(const uint8_t *p) { return (uint16_t)(p[0] << 8 | p[1]); }
static uint32_t be32(const uint8_t *p) { return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }

void MHKPaletteExpand(const uint8_t *data, size_t length, uint8_t out[768])
{
    if (length < 8) {
        for (int i = 0; i < 256; i++)
            out[i * 3] = out[i * 3 + 1] = out[i * 3 + 2] = (uint8_t)i;
        return;
    }
    memset(out, 0, 768);
    memset(out, 255, 3);
    unsigned first = be16(data), count = be16(data + 2);
    for (unsigned k = 0; k < count; k++) {
        size_t o = 4 + (size_t)k * 4;
        if (first + k < 256 && o + 3 <= length)
            memcpy(out + (first + k) * 3, data + o, 3);
    }
}

static void ReleasePixels(void *info, const void *pixels, size_t size)
{
    free((void *)pixels);
}

static CGImageRef ImageFromRGBA(uint8_t *rgba, size_t w, size_t h)
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGDataProviderRef provider = CGDataProviderCreateWithData(NULL, rgba, w * h * 4, ReleasePixels);
    CGImageRef image = CGImageCreate(w, h, 8, 32, w * 4, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrderDefault, provider, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(provider);
    CGColorSpaceRelease(space);
    return image;
}

CGImageRef MHKImageCreate(const uint8_t *data, size_t length, const uint8_t *palette)
{
    if (length < 8)
        return NULL;
    size_t w = be16(data) & 0x3fff, h = be16(data + 2) & 0x3fff, bpr = be16(data + 4) & 0x3fff;
    unsigned format = be16(data + 6), depth = format & 7, pack = format & 0xf00;
    const uint8_t *body = data + 8;
    size_t bodyLength = length - 8;
    uint8_t *inflated = NULL;
    if (!w || !h)
        return NULL;
    if (pack == 0xf00) {
        // The packed data starts with a four-byte codec tag, "jpeg" or "png\0".
        BOOL isPNG = bodyLength >= 4 && !memcmp(body, "png", 4);
        const uint8_t *soi = isPNG ? memmem(body, bodyLength, "\x89PNG", 4) : memmem(body, bodyLength, "\xff\xd8", 2);
        if (!soi)
            return NULL;
        CFDataRef jpeg = CFDataCreate(NULL, soi, (CFIndex)(bodyLength - (size_t)(soi - body)));
        CGImageSourceRef source = CGImageSourceCreateWithData(jpeg, NULL);
        CFRelease(jpeg);
        if (!source)
            return NULL;
        CGImageRef decoded = CGImageSourceCreateImageAtIndex(source, 0, NULL);
        CFRelease(source);
        if (!decoded)
            return NULL;
        // Redraw into a known RGBA layout so every decoder path returns the same format.
        size_t dw = CGImageGetWidth(decoded), dh = CGImageGetHeight(decoded);
        uint8_t *rgba = calloc(dw * dh, 4);
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef context = CGBitmapContextCreate(rgba, dw, dh, 8, dw * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(space);
        CGContextDrawImage(context, CGRectMake(0, 0, dw, dh), decoded);
        CGContextRelease(context);
        CGImageRelease(decoded);
        return ImageFromRGBA(rgba, dw, dh);
    }
    if (pack == 0x300) {
        // u16, u16, u32 compressed length, then the zlib stream.
        if (bodyLength < 8)
            return NULL;
        uLong compressed = be32(body + 4);
        if (compressed > bodyLength - 8)
            return NULL;
        uLongf size = (uLongf)(bpr * h);
        inflated = malloc(size ? size : 1);
        if (uncompress(inflated, &size, body + 8, compressed) != Z_OK && size < bpr * h) {
            free(inflated);
            return NULL;
        }
        body = inflated;
        bodyLength = size;
    } else if (pack != 0) {
        return NULL;
    }
    if (bpr * h > bodyLength) {
        free(inflated);
        return NULL;
    }
    uint8_t *rgba = calloc(w * h, 4);
    uint8_t grey[768];
    if (depth == 2 && !palette) {
        MHKPaletteExpand(NULL, 0, grey);
        palette = grey;
    }
    for (size_t y = 0; y < h; y++) {
        const uint8_t *row = body + y * bpr;
        uint8_t *out = rgba + y * w * 4;
        for (size_t x = 0; x < w; x++, out += 4) {
            if (depth == 5) {
                // Stored as ARGB; premultiply for the image's layout.
                uint8_t a = row[x * 4];
                out[0] = (uint8_t)(row[x * 4 + 1] * a / 255);
                out[1] = (uint8_t)(row[x * 4 + 2] * a / 255);
                out[2] = (uint8_t)(row[x * 4 + 3] * a / 255);
                out[3] = a;
            } else if (depth == 3) {
                unsigned v = be16(row + x * 2);
                out[0] = (uint8_t)((v >> 10 & 31) * 255 / 31);
                out[1] = (uint8_t)((v >> 5 & 31) * 255 / 31);
                out[2] = (uint8_t)((v & 31) * 255 / 31);
                out[3] = 255;
            } else if (depth == 2) {
                const uint8_t *c = palette + row[x] * 3;
                out[0] = c[0]; out[1] = c[1]; out[2] = c[2]; out[3] = 255;
            } else {
                free(rgba);
                free(inflated);
                return NULL;
            }
        }
    }
    free(inflated);
    return ImageFromRGBA(rgba, w, h);
}

size_t MHKImageCreateCels(const uint8_t *data, size_t length, const uint8_t *palette, CGImageRef *out, size_t capacity)
{
    if (length < 8)
        return 0;
    size_t count = be16(data);
    unsigned format = be16(data + 6);
    const uint8_t *table = data;
    size_t tableLength = length;
    uint8_t *inflated = NULL;
    if ((format & 0xf00) == 0x300) {
        if (length < 16)
            return 0;
        uLong compressed = be32(data + 12);
        if (compressed > length - 16)
            return 0;
        // The inflated size is not stored; grow until the stream fits.
        uLongf size = (uLongf)(compressed * 8 + 65536);
        for (;;) {
            inflated = realloc(inflated, 8 + size);
            uLongf got = size;
            int result = uncompress(inflated + 8, &got, data + 16, compressed);
            if (result == Z_OK) { size = got; break; }
            if (result != Z_BUF_ERROR || size > (1u << 30)) { free(inflated); return 0; }
            size *= 4;
        }
        memcpy(inflated, data, 8);
        table = inflated;
        tableLength = 8 + size;
    }
    if (8 + count * 4 > tableLength) {
        free(inflated);
        return 0;
    }
    for (size_t i = 0; i < count && i < capacity; i++) {
        size_t start = be32(table + 8 + i * 4);
        size_t end = i + 1 < count ? be32(table + 8 + (i + 1) * 4) : tableLength;
        out[i] = (start < end && end <= tableLength) ? MHKImageCreate(table + start, end - start, palette) : NULL;
    }
    free(inflated);
    return count;
}
