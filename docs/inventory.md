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
