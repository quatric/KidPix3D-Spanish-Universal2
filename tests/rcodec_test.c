// RCodec: the LZSS decoder (both variants), round-tripped through an encoder written here, and the sound description conversion.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/Engine/RCodec.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

// A greedy encoder for the format: window of the last 1024 output bytes, matches of 3 to 66 bytes, flag bit 1 = literal.
static size_t encode(const uint8_t *src, size_t n, uint8_t *dst, int be)
{
    size_t i = 0, o = 0;
    while (i < n) {
        size_t flagAt = o++; uint8_t flag = 0;
        for (int bit = 0; bit < 8 && i < n; bit++) {
            size_t bestLen = 0, bestPos = 0;
            for (size_t back = 1; back <= 1000 && back <= i; back++) {
                size_t l = 0;
                while (l < 66 && i + l < n && src[i + l - back] == src[i + l]) l++;
                if (l > bestLen) { bestLen = l; bestPos = back; }
            }
            if (bestLen >= 3) {
                unsigned slot = (unsigned)((i - bestPos) & 0x3ff);                 // the window slot of the first byte copied
                unsigned w = ((unsigned)(bestLen - 3) << 10) | ((slot - 0x42) & 0x3ff);
                if (be) { dst[o++] = (uint8_t)(w >> 8); dst[o++] = (uint8_t)w; } else { dst[o++] = (uint8_t)w; dst[o++] = (uint8_t)(w >> 8); }
                i += bestLen;
            } else { flag |= (uint8_t)(1 << bit); dst[o++] = src[i++]; }
        }
        dst[flagAt] = flag;
    }
    return o;
}

int main(void)
{
    enum { N = 6000 };
    static uint8_t src[N], enc[N * 2], dec[N + 16];
    srand(7);
    for (int i = 0; i < N; i++) src[i] = (uint8_t)(i % 97 < 60 ? "kid pix three d "[i % 16] : rand());   // text-like runs with noise: references and literals
    size_t e = encode(src, N, enc, 0);
    CHECK(e < N);
    memset(dec, 0xaa, sizeof dec);
    CHECK(RLzssDecode(dec, enc, N, 0) == 0 && memcmp(dec, src, N) == 0 && dec[N] == 0xaa);
    // a size that cuts the last item
    memset(dec, 0xaa, sizeof dec);
    RLzssDecode(dec, enc, N - 5, 0);
    CHECK(memcmp(dec, src, N - 5) == 0 && dec[N - 5] == 0xaa);
    // the big endian variant: references read as big endian words. (Eight literals in a row take the byte-reversing path, so test data without a full literal group.)
    static uint8_t rep[N]; for (int i = 0; i < N; i++) rep[i] = i < 16 ? (uint8_t)('A' + i) : rep[i - 16];
    size_t e2 = encode(rep, N, enc, 1);
    memset(dec, 0, sizeof dec);
    // the first 16 bytes are literals and a literal group flag is 0xff only when eight in a row: the encoder's first flag byte is 0xff, so reverse groups of four there
    RLzssDecode(dec, enc, N, 1);
    uint8_t want[16]; memcpy(want, rep, 16);
    for (int g = 0; g < 16; g += 4) { uint8_t t[4]; for (int k = 0; k < 4; k++) t[k] = want[g + 3 - k]; memcpy(want + g, t, 4); }
    CHECK(e2 < N && memcmp(dec, want, 16) == 0);   // only the literal groups are compared: later references read the reversed window, as in the binary
    // a stream of one 0xff group, swapped and plain
    uint8_t one[10] = {0xff, 1, 2, 3, 4, 5, 6, 7, 8, 0}, o8[8];
    RLzssDecode(o8, one, 8, 0); CHECK(o8[0] == 1 && o8[7] == 8);
    RLzssDecode(o8, one, 8, 1); CHECK(o8[0] == 4 && o8[3] == 1 && o8[4] == 8 && o8[7] == 5);

    // sound descriptions
    uint32_t d[7];
    RAudioFormat pcm16 = {44100.0, 0x6c70636d, 4, 4, 1, 4, 2, 16};          // signed integer, little endian
    CHECK(RSoundDescriptionFromFormat(&pcm16, d) == 0 && d[1] == 0x736f7774 && ((uint16_t *)d)[4] == 2 && ((uint16_t *)d)[5] == 16 && d[3] == (44100u << 16));
    pcm16.flags = 6; RSoundDescriptionFromFormat(&pcm16, d); CHECK(d[1] == 0x74776f73);
    RAudioFormat pcm8 = {8000.0, 0x6c70636d, 0, 1, 1, 1, 1, 8};
    RSoundDescriptionFromFormat(&pcm8, d); CHECK(d[1] == 0x4e4f4e45 && ((uint16_t *)d)[5] == 8);
    pcm8.flags = 2; RSoundDescriptionFromFormat(&pcm8, d); CHECK(d[1] == 0x72617720);
    pcm8.flags = 1; RSoundDescriptionFromFormat(&pcm8, d); CHECK(d[1] == 0);
    RAudioFormat f32 = {48000.0, 0x6c70636d, 1, 4, 1, 4, 2, 32};
    RSoundDescriptionFromFormat(&f32, d); CHECK(d[1] == 0x666c3332 && ((uint16_t *)d)[5] == 16);
    f32.flags = 4; RSoundDescriptionFromFormat(&f32, d); CHECK(d[1] == (uint32_t)(0xc8c53b37u + 0x696e3332u));
    f32.flags = 6; RSoundDescriptionFromFormat(&f32, d); CHECK(d[1] == 0x696e3332);
    f32.flags = 0; memset(d, 0, sizeof d); CHECK(RSoundDescriptionFromFormat(&f32, d) == 0 && d[1] == 0);   // 32 bit, not float, not integer: no code
    RAudioFormat f64 = {1.0, 0x6c70636d, 1, 8, 1, 8, 1, 64};
    RSoundDescriptionFromFormat(&f64, d); CHECK(d[1] == 0x666c3634);
    RAudioFormat p24 = {1.0, 0x6c70636d, 4, 3, 1, 3, 1, 24};
    RSoundDescriptionFromFormat(&p24, d); CHECK(d[1] == 0x696e3234 && ((uint16_t *)d)[5] == 16);
    RAudioFormat odd = {1.0, 0x6c70636d, 0x7f, 3, 1, 3, 1, 12};
    CHECK(RSoundDescriptionFromFormat(&odd, d) == 0xffffd58c);
    RAudioFormat adpcm = {22050.0, 0x696d6134, 0x55, 34, 64, 0, 1, 4};
    CHECK(RSoundDescriptionFromFormat(&adpcm, d) == 0 && d[1] == 0x696d6134 && d[0] == 0x55);
    printf(fails ? "%d failed\n" : "all passed\n", fails);
    return fails != 0;
}
