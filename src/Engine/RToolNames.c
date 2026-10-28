// The engine's tool table (FUN_0013f011 indexes the pointer array at 0x355380 of the i386 binary).
// Generated from the binary; entry 138 is an empty string and entry 140 a null pointer in the original.
#include "RToolNames.h"

static const char *const kNames[RToolCount] = {
    "RealBrush", // 0
    "Airbrush", // 1
    "BristleBrush", // 2
    "ExtrusionBrush", // 3
    "CustomBrush1", // 4
    "CustomBrush2", // 5
    "CustomBrush3", // 6
    "CustomBrush4", // 7
    "CustomBrush5", // 8
    "CustomBrush6", // 9
    "CustomBrush7", // 10
    "CustomBrush8", // 11
    "CustomBrush9", // 12
    "CustomBrush10", // 13
    "CustomBrush11", // 14
    "CustomBrush12", // 15
    "CustomBrush13", // 16
    "CustomBrush14", // 17
    "CustomBrush15", // 18
    "CustomBrush16", // 19
    "Madona", // 20
    "Drippy", // 21
    "Spiral", // 22
    "Poly", // 23
    "TriSpin", // 24
    "WhispyCircle", // 25
    "Particle", // 26
    "Garland", // 27
    "LeakyPen", // 28
    "ScratchyPen", // 29
    "LoopingLine", // 30
    "LoopingLine2", // 31
    "Bricks", // 32
    "Log", // 33
    "Window", // 34
    "Door", // 35
    "DoorPlain", // 36
    "Roof", // 37
    "DotToDot", // 38
    "ABC", // 39
    "Rainbow", // 40
    "ColorTile", // 41
    "8WayMirror", // 42
    "Splat", // 43
    "Tree", // 44
    "CustomVoiceBrush1", // 45
    "CustomVoiceBrush2", // 46
    "CustomVoiceBrush3", // 47
    "CustomVoiceBrush4", // 48
    "CustomVoiceBrush5", // 49
    "CustomVoiceBrush6", // 50
    "CustomVoiceBrush7", // 51
    "CustomVoiceBrush8", // 52
    "CustomVoiceBrush9", // 53
    "CustomVoiceBrush10", // 54
    "Touchless1", // 55
    "Touchless2", // 56
    "Touchless3", // 57
    "Touchless4", // 58
    "Touchless5", // 59
    "Touchless6", // 60
    "Touchless7", // 61
    "Touchless8", // 62
    "Touchless9", // 63
    "Touchless10", // 64
    "XRay", // 65
    "Nuclear", // 66
    "Emboss", // 67
    "Lighten", // 68
    "Sepia", // 69
    "Colorize", // 70
    "ColorCycle", // 71
    "StripColor", // 72
    "Pointilize", // 73
    "Posterize", // 74
    "Solarize", // 75
    "Pinch", // 76
    "Spherize", // 77
    "Ripple", // 78
    "Bubbles", // 79
    "Burlap", // 80
    "Whirl", // 81
    "Pulse", // 82
    "Wavelet", // 83
    "Shear", // 84
    "Flip", // 85
    "Mosaic", // 86
    "SmearBrush", // 87
    "BlurBrush", // 88
    "GreyscaleBrush", // 89
    "ColorizeBrush", // 90
    "XRayBrush", // 91
    "EmbossBrush", // 92
    "EdgeBrush", // 93
    "NuclearBrush", // 94
    "SolarizeBrush", // 95
    "HueShiftBrush", // 96
    "PosterizeBrush", // 97
    "MosaicBrush", // 98
    "Circle", // 99
    "Chalk", // 100
    "Crayon", // 101
    "Marker", // 102
    "ModifierLine", // 103
    "ModifierCurve", // 104
    "ModifierOSquare", // 105
    "ModifierFSquare", // 106
    "ModifierOCircle", // 107
    "ModifierFCircle", // 108
    "ModifierOPoly", // 109
    "ModifierFPoly", // 110
    "ModifierCutFree", // 111
    "ModifierCutCircle", // 112
    "ModifierCutSquare", // 113
    "ModifierCutPoly", // 114
    "Eraser", // 115
    "FillSolid", // 116
    "FillPattern", // 117
    "FillGradient", // 118
    "SprayGun", // 119
    "SimpleBitmap", // 120
    "CyclicBitmap", // 121
    "MarchingAnts", // 122
    "Firecracker", // 123
    "ClockFace", // 124
    "IrisHeart", // 125
    "IrisStar", // 126
    "Windmill", // 127
    "PageTear", // 128
    "SquareSpiral", // 129
    "Implode", // 130
    "Engulf", // 131
    "Fade", // 132
    "Explode", // 133
    "Kaleidoscope", // 134
    "Waterfall", // 135
    "WipeRight", // 136
    "Vanish", // 137
    "", // 138
    "WaterCleaner", // 139
    0, // 140
};

const char *RToolName(unsigned index) { return index < RToolCount ? kNames[index] : 0; }

int RToolIndex(const char *name)
{
    for (unsigned i = 0; i < RToolCount; i++) {
        const char *a = kNames[i], *b = name;
        while (a && *a && *a == *b) { a++; b++; }
        if (a && !*a && !*b) return (int)i;
    }
    return -1;
}
