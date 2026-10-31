// Pure codecs and format converters of the engine, ported from the decompiled i386 functions.
#ifndef RCODEC_H
#define RCODEC_H
#include <stdint.h>
#include <stddef.h>

// FUN_00226be9 (swapped = 0) and FUN_001b840b (swapped = 1): the engine's LZSS decoder. The input is groups of a flag byte and up to eight items, lowest flag bit
// first: bit 1 a literal byte, bit 0 a 16 bit reference whose top six bits plus 3 are the length (3 to 66) and whose low ten bits plus 0x42 (mod 1024) are a
// position in the 1024 byte window of the last output (the window is the output itself: position p means the byte whose output index has the low ten bits p, the
// latest such). The word is little endian in the first variant and big endian in the second. A flag byte of 0xff with room for eight more bytes copies eight literals
// at once; the second variant byte-reverses each four of them on that path (as the binary does, on its 32 bit stores). Decodes `size` bytes (the last item is cut
// to fit) and returns 0; the window before the first 1024 bytes reads as zeros.
int RLzssDecode(uint8_t *out, const uint8_t *in, uint32_t size, int swapped);

// FUN_001e4b76: describes an audio stream (an AudioStreamBasicDescription as 8 + 4 * 4 + 4 + 4 + 4 + 8 bytes: rate, format id, flags, bytes per packet, frames per
// packet, bytes per frame, channels, bits per channel) as the sound description the engine uses: out[0] = 0, out[1] = the format code, the channel count and
// sample size (16 bit values at byte offsets 8 and 10 of out), out[3] = the rate as 16.16 fixed, out[4..6] = 0. For linear PCM the code is chosen from the
// bit depth and flags with the binary's constants (0x4e4f4e45 "NONE", 0x72617720 "raw ", 0x74776f73, 0x736f7774, 0x696e3234, 0x696e3332, 0x32336e69,
// 0x666c3332, 0x666c3634, 0x32336e69); a non-PCM format id is passed through with its flags in out[0]. Returns 0, 0xffffd58c for an unknown flag word, or 0 with the
// code left 0 where the binary leaves it (e.g. 24 bit data that is not signed).
typedef struct RAudioFormat { double rate; uint32_t formatID, flags, bytesPerPacket, framesPerPacket, bytesPerFrame, channels, bitsPerChannel; } RAudioFormat;
uint32_t RSoundDescriptionFromFormat(const RAudioFormat *f, uint32_t out[7]);
#endif
