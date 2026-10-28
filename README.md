# Kid Pix 3D Universal 2

Port of Kid Pix 3D 2.2.4 (build 1137, `com.mackiev.kidpix3d`) to x86_64 and arm64.
The shipped app is i386 + ppc only (Carbon/Cocoa, QuickTime, QTKit, AGL/OpenGL,
ATSU), so it cannot run on current macOS. Approach follows the HyperStudio
Author port: decompile the thin i386 slices with Ghidra (`tools/decompile.sh`),
rebuild as Objective-C/C++ source, build a Universal 2 bundle.

## Layout
- `tools/` decompile and analysis helpers (shared with the HyperStudio port)
- `tools/kp3d/` extractor for the installer payload (`Archive.zp`)
- `analysis/` thin i386 slices and decompiler output (not committed)
- `docs/` notes: `docs/inventory.md`
- `src/` ported sources

## Getting the original
Download the DMG from the vendor mirror, then run `tools/kp3d/split.py` and
`tools/kp3d/align2.py` to rebuild the app bundle under `orig/`. The original
app is not committed.

## Build
`make` builds the ported frameworks into `build/Frameworks/`.
`tools/mkbundle.sh` assembles `build/Kid Pix 3D.app`, a Universal 2 host shell that loads
the ported frameworks and the original resources. The drawing engine is not ported yet,
so the shell only shows the About artwork.
