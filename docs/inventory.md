# Inventory of Kid Pix 3D 2.2.4

Payload: `Kid Pix Installer.app/Contents/Resources/Archive.zp` (zlib records,
9-byte record headers `ff 00 <prev size:3> <4 bytes>`, 1 MiB chunks, some records
stored raw) plus the file tree and symlinks in `Archive.zplist`. 371 logical
files; `Contents/PkgInfo` is not stored (`APPL????`).

| Binary | i386 bytes | Notes |
|---|---|---|
| MacOS/Kid Pix 3D | 3,812,816 | stripped C++ engine ("Rembrandt"), 238 ObjC classes, 2057 undefined imports |
| Frameworks/GData | 1,014,912 | |
| SMKiAppsImport | 214,064 | iPhoto/iTunes import (plus PlugIns CarboniPhoto, CarboniTunes) |
| SMKAudioFoundation | 200,208 | CoreAudio/AudioUnit |
| SMKCarbonKit | 142,944 | |
| SMKiMovieExport | 133,360 | |
| SMKCoreAdditions | 85,664 | |
| SMKFoundation | 49,632 | |
| SMKCheckForUpdates | 35,456 | |
| Helpers/FontLoader, QuickLook plugin, SMKPrintExtention, SMKXSpellChecker | small | |

Removed or unavailable on arm64 macOS and needing replacements: QuickTime
(Movie Toolbox, QTKit), AGL, ATSU, much of Carbon/HIToolbox, QTCapture*.

Data (Mohawk `MHWK` libraries, TIFF/PNG art, plists, icns) is architecture
independent and is used as is.

## Decompilation status
Ghidra output exists for all nine i386 binaries (`analysis/decomp/`, not committed).

| Binary | Functions | ObjC classes | Port status |
|---|---|---|---|
| SMKFoundation | 77 | 11 | ported, tested (x86_64, arm64) |
| SMKCoreAdditions | 277 | 0 | ported, tested |
| SMKCheckForUpdates | 30 | 0 | ported (NSURLSession), tested |
| SMKCarbonKit | 339 | 0 | not started (32-bit Carbon controls, QuickDraw GWorld) |
| SMKAudioFoundation | 690 | 2 categories | not started (AudioUnit graph, QuickTime audio) |
| SMKiMovieExport | 256 | several | not started (QuickTime export) |
| SMKiAppsImport | 706 | 11 | not started (iPhoto/iTunes import) |
| GData | ~4700 methods | 516 | not started (YouTube client, retired API) |
| Kid Pix 3D (main) | 13,910 | 71 | not started (stripped C++ engine, no symbols) |

The main executable has no C++ symbols, so its engine ("Rembrandt") has to be
rebuilt from decompiled code. That is the bulk of the remaining work.

## Imports of the main executable by area (2057 undefined symbols, rough name-based grouping)
| Area | Symbols |
|---|---|
| HIToolbox, Carbon events, windows, controls | ~244 |
| QuickDraw, GWorld, regions, handles | ~170 |
| QuickTime movies and media | ~145 |
| OpenGL / AGL | ~98 |
| Core Audio / AudioUnit / Component Manager | ~59 |
| Apple Events, FS, alias | ~56 |
| CoreFoundation, CoreGraphics, IO, Foundation | ~324 |
| other (libc, libstdc++, Cocoa classes) | ~961 |

Roughly 700 imported symbols belong to APIs that are gone or unavailable for 64-bit.

## Engine structure from RTTI
The main executable keeps its C++ type information: 572 classes, 342 of them in the `Rembrandt`
namespace (tools `RTool`, `RToolMgr`, brushes such as `RPixelFXBrush`, `RGreyscaleBrush`,
`RSolarizeBrush`). `tools/kp3d/vtables.py` maps each class to its vtable and the decompiled functions
of its slots; the slots a brush overrides lead to its pixel function. The colour effects of the
effect brushes (greyscale, solarize, posterize, hue shift, nuclear) are ported in `src/Effects/`.
