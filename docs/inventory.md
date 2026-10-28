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
| SMKCarbonKit | 339 | 0 | image loaders ported on ImageIO (src/SMKCarbonKit); Carbon controls (CustomControl, CustomWindow, ScrollTextBox) and QuickDraw GWorld code not ported |
| SMKAudioFoundation | 690 | 2 categories | NSString categories ported (src/SMKAudioFoundation); the C audio code (AudioUnit graph, QuickTime audio) is not |
| SMKiMovieExport | 256 | several | keyword translator, video standard mapping and status strings ported (src/SMKiMovieExport); exporter, project and track classes not ported |
| SMKiAppsImport | 706 | 11 | helpers ported (src/SMKiAppsImport: folder sorting, home URL, path filtering, app version checks); iPhoto/iTunes/Photos data providers and the import panel not ported |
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

## Effect brush notes
- `RPixelFXBrush` (75 vtable slots): slot 66 is the per-pixel hook `(this, ?, uint32 *pixel)`; the pixel word has
  the alpha-like byte in the low 8 bits and the colour bytes above it. The base version inverts the colour.
  Greyscale, Solarize, Posterize, Hue Shift, Nuclear, Emboss and Edge override slot 66 or slot 74 and are
  ported in `src/Effects/`. Mosaic overrides slot 66 too but derives its source pixel from raw buffer
  addresses and the buffer's row length (`this + 0x100`), so porting it needs the buffer classes
  (`RSimpleBitmap`, `RPixelMapBGAIterator`, `RCanvas`) first.
- The whole-picture version of the loop is slot 53 of the `RPixelFX` family (`RSepia` `FUN_00019d14`, `RLighten`
  `FUN_00017834`): two row pointers (`this + 0x19c` source, `+ 0x1a0` destination) advance by the strides at
  `+ 0x140` and `+ 0x168` for `+ 0x1c6` rows, and by 4 bytes for `+ 0x1c4` pixels per row; each pixel goes through a
  small function that unpacks the word into the three colour bytes at `+ 0x1f4`..`0x1f6`, applies the effect and
  stores the word back with alpha `0xff`. Sepia is hue 27, saturation 127, value + 16 (below 240); Lighten adds 8 to
  each channel (alternate mode: subtracts 8). Both are ported in `src/Effects/`.

## Graphics layer
`RSimpleBitmap` and `RAlphaSimpleBitmap` (50 vtable slots each, code around `0x137e00-0x13e000`) wrap
QuickDraw GWorlds and pixel maps: their methods call small QuickDraw helpers (`0x22xxxx-0x24xxxx`) with
rectangles stored as four shorts (top, left, bottom, right) and a pixel-map handle at `this + 0xf0`.
There is no 64-bit QuickDraw, so these classes are not translated: the port re-implements the drawing
layer on Core Graphics bitmaps (`src/App/KPCanvasView.m` is the first piece) and ports the engine's
algorithms (colour effects, resource decoding) on top of it.

## Resource formats read by the port
- tMOV: complete QuickTime files; all 100 movies of the Movies libraries play through AVFoundation (src/MHK/MHKMovie, tests/mhk_movie.m).
- t3DA: pre-rendered sprite frames of the 3D toons and picture frames, two PNGs per frame, not 3D geometry (src/MHK/MHK3DA, tests/mhk_3da.m: 126 resources, about 13,000 pictures decode).
- tSWF (Stickers, 2D Toons): SWF 3 to 10 using only DefineShape/2/3, DefineBitsLossless/2, PlaceObject2/RemoveObject2, SetBackgroundColor and ShowFrame; no sprites, scripts or sounds. Rendered with Core Graphics (src/MHK/MHKSWF, tests/mhk_swf.m: all 974 resources, 3,702 frames render non-blank on arm64 and x86_64; checked by eye on stickers and toon frames, no reference renderer was used).

## Tools of the host shell
Ported from the decompiled code: Greyscale, Solarize, Posterize, Hue Shift, Nuclear, Emboss, Edge, X-ray, Sepia, Lighten and Darken (the base pixel effect of `RPixelFXBrush`, which inverts the colour byte by byte). The other tools of the shell are written from the class names in the engine (`RFill`, `RLine`, `RSprayGun`, `RBlurBrush`, `RMosaicBrush`, `RSmearBrush`, stamps) and behave plausibly, not identically. Pointilize (hue jitter of -60..60 degrees, value gain of 0..127, wrapping bytes as the engine does) and Flip (left-right, or top-bottom in its alternate mode) are ported too, and Pulse and Kaleidoscope (`FUN_00017644`: angle times 2n, distance over n pi / 2, read from the rotated direction; the shell uses n = 3) are further mappings of the warp driver (`FUN_00018f36`). The geometric effects Pinch, Spherize, Ripple, Whirl, Pulse and Shear are ported from slot 53 of `RPinch`, `RSpherize`, `RRipple`, `RWhirl`, `RShear` (`src/Effects/KPWarpEffects`): each destination pixel reads the source pixel found by a closed-form mapping of its offset from the effect's centre (Pinch: sqrt(r R); Spherize: r r / R; Whirl: turn by sqrt(r R) / r * pi / (6 / n); Ripple: sine waves; Shear: random row offsets of up to 3 n pixels), R being half the larger side. The engine's strength `n` (`this + 0x1c8`) and its defaults are not known; the shell uses 1 (2 for Ripple). The shell applies them to the whole canvas around the clicked point. Colorize (`RColorizeBrush` slot 66, `FUN_0012288e`) is ported: the pixel keeps its value and takes the brush colour's hue and saturation (the engine then blends with a coverage value whose type Ghidra could not settle; the shell uses full coverage). Notes on brushes not ported: `RAirbrush` (slots 63/64: each candidate pixel is painted with probability 1/(n + 1), n at `this + 0x186`, with a random strength of 1..(`this + 0x188` + 1) times 255) and `RBristleBrush` (slot 63 returns 254 times `this + 0x188`; slot 64 paints a pixel when a random number in 0...`this + 0x19c` is 0) are `RRealBrush` subclasses that differ only in these two hooks and the constructor, and the shared `RRealBrush` blend (`FUN_0012a9cc`) is ported: a brush pixel of coverage c (255 counts as 254) is mixed into the picture with the factor c / d, d being the denominator from slot 63, as `brush * f + dest * (1 - f)` per channel (`KPBrushFactor`, `KPBlendBrushChannel`). The shell's Airbrush uses it with the engine's hooks but guessed settings (m = 2, n = 3). The gradient fill (`RGradientFill`) draws through OpenGL calls (`glPushMatrix`, textures) and the other fills (`RSolidFill`, `RPatternFill`) share a fill base with 243 vtable slots, so they were not ported; the shell's Fill is a flood fill and Square and Circle are plain filled shapes (`RFilledSquare`, `RFilledCircle` not read). Engine tools not yet in the shell: `RBristleBrush`, `RExtrusionBrush`, `RGradientFill`, `RPatternFill`, `RLeakyPen`, `RLoopingLine`, `RFilledPoly`, `RRainbow` (not an effect: its code places a rectangle from the pointer position and the tool's size, so it needs the tool and page classes first), text, the 16 custom brushes and the voice brushes.

## Tool manager (`RToolMgr`)
`RToolMgr` has 10 vtable slots; its message handler (slot 2, `FUN_0013e5d8`) switches on a four-character event code in the message at `+ 8` and forwards to the active tool (`this + 0x20`) through that tool's vtable (slots at `+ 0x38`, `+ 0x70`, `+ 0x74`): `tclk` (tool clicked) and `tulk` (tool unclicked) call the tool's slots 28 and 29, `tfst` (tool first) calls the manager's own slots 4 and 5, `chng` copies five words of tool settings (`this + 0x24..0x34`) from the message, `born` makes the message's object the active tool, `acct` and `dact` toggle the tool's active flag, and `kild` clears it. So the engine is message driven: tools are objects created and activated by messages from the page and palette code, which is why single tools cannot be lifted out of it without those classes.

## Documents and templates
- The app registers `.kpx` and `.kpp` documents and `.kpt` templates; `Tools.plist` lists only the 19 "movie tools" (Bacteries, Balloons, Beetles, ... Things) by name.
- The 25 `Idea Machine/*.kpt` templates in the app's resources are Mohawk archives (`tBMP` x2, `tRem`, `tTHM`, `tWAV`): two 720x542 line-art pages (a colouring-book picture and a variant), settings, a thumbnail and an embedded sound archive. The existing reader decodes all of them (`tools: build/kptsheet` was a throwaway contact sheet); the shell's Template button loads the first picture as the canvas background, and Fill treats its lines as borders. The `.kpx` and `.kpp` formats are not read.

## The "movie tools"
`Tools.plist` names 19 movie tools (Bacteries, Balloons, Beetles, Bossoms, Bubbles, ColorWater, Fairygirls, Fires, Fishes, Flowers, Frogs, Hearts, Ice, Mushrooms, Popcorn, Rabbits, Rollerguys, Stars, Things). No resource archive carries them (`SYSTEM.MHK` holds only a cursor, the libraries have no matching folder, and the names in the binary sit in a table next to the iTunes/Lightboard import code), so they are probably produced by the engine's particle classes (`RParticle`, `RSplat`, `RDrippy`, `RSprayGun`, `RWackyBrush`) rather than played from files; that code was not read. `LibraryItems.strings` only repeats the `tATX` titles already stored in the library archives.

## Splat
`RSplat` (`FUN_00139dbe`) reads the keyboard through `GetKeys` (`FUN_00218f3e(1, 2, 4, 8)` test Control, Command, Shift and Option). Per click it draws six shapes: with Shift up the colour is random per shape, otherwise the brush colour; with Option up the shape is a circle of radius 3..8 times the brush size, centred up to twice that radius away in each axis, otherwise a polygon through points scattered 5, 11 and 17 sizes around the click; with Command up it is filled (even-odd), otherwise stroked with the brush size as line width. The shell's Splat does this (a triangle for the polygon, brush size / 3 as the engine's size) and reads the modifiers from `NSEvent`.

## Bristle
The shell's Bristle uses the shared real-brush blend with the `RBristleBrush` hooks (paint when a random number in 0...m is 0; denominator 254 k) and the guessed m = 1, k = 1 along the stroke, radius one brush size.

## Rainbow
`RRainbow` slot 19 (`FUN_00136d16`, display lists from `FUN_001368a0`) draws a rainbow arch inside the dragged rectangle, standing on its bottom edge: a half ring of 61 steps (180 to 360 degrees) whose outer edge is the ellipse that fills the rectangle and whose inner edge is that ellipse scaled by 0.7 (0.85 with Option held; the engine builds a third list with 0.4). A 16 texel RGBA ramp (the bytes at 0x370e20: four transparent texels, violet, purple, blue, cyan, green, lime, yellow, orange, red, a transparent last two) is laid across the band with linear filtering, the outer edge at texture coordinate 0.25 and the inner at 0.9375, and blended with alpha 0.6 (1.0 with Command, 0.3 with Shift). `src/Effects/KPRainbow` does it per pixel (`tests/rainbow_test.c`); the shell draws it when the drag ends. The texture environment mode is garbled in the decompile; modulate with a white colour is assumed.

## Gradient
The shell's Gradient lays a linear gradient from the brush colour (first point) to white (second point) behind the existing paint. It is not `RGradientFill`, which draws through OpenGL.

## Leaky pen and Looping line
Both are the shell's own readings of the names. Leaky pen draws a pen line and, one segment in six, a 10..40 pixel drip downward. Looping line moves the pen point in a circle of one brush size around the pointer, with the phase taken from the position so loops continue between segments. The engine's `RLeakyPen` reads its settings (for example `maxMovement`) from a settings dictionary and draws through other classes; its behaviour was not recovered.

## Pattern
The shell's Pattern fills the dragged box with diagonal stripes in the brush colour. It is not `RPatternFill`, which shares the 243-slot fill base and was not read.

## The engine's tool table
`FUN_0013f011` maps a tool index (0..140) to a name through the pointer table at 0x355380; the names are in `src/Engine/RToolNames.c` (with a test). The `RToolMgr` handler uses these indexes, and `FUN_0013cee4` looks up the display name of the tool in a `ToolNames` string table by the same index. Groups: brushes 0 to 3 (RealBrush, Airbrush, BristleBrush, ExtrusionBrush), 16 custom brushes (4 to 19), pen and shape tools 20 to 44 (Madona, Drippy, Spiral, Poly, TriSpin, WhispyCircle, Particle, Garland, LeakyPen, ScratchyPen, LoopingLine, LoopingLine2, Bricks, Log, Window, Door, DoorPlain, Roof, DotToDot, ABC, Rainbow, ColorTile, 8WayMirror, Splat, Tree), 10 custom voice brushes (45 to 54), 10 touchless tools (55 to 64), the effects 65 to 98 (including ColorCycle, StripColor, Bubbles, Burlap, Wavelet beside the ones in the shell), Circle, Chalk, Crayon, Marker, the modifier tools (lines, curves, outlined and filled squares, circles and polygons, and the four cut tools, 103 to 114), Eraser, the fills (FillSolid, FillPattern, FillGradient), SprayGun, SimpleBitmap and CyclicBitmap, and the screen transitions 122 to 137 (MarchingAnts, Firecracker, ClockFace, IrisHeart, IrisStar, Windmill, PageTear, SquareSpiral, Implode, Engulf, Fade, Explode, Kaleidoscope, Waterfall, WipeRight, Vanish), then WaterCleaner. So the "movie tools" of the shell's list are tools in this table only where their names appear (Bubbles); the 19 particle-movie tools are not in it and come from another table.

## Wavelet
`RWavelet` slot 53 (`FUN_0001bcec`) is another warp-driver effect; its mapping (`FUN_0001bf30`) is in `KPWarpPoint` as `KPWarpWavelet`: inside the radius (half the larger side) the angle turns by n sin(2 pi r / R) / (2 pi) (the other way in the alternate mode), the distance stays. The shell uses n = 3; the engine stores n at `this + 0x1c8`. `RStripColor` (slot 53 `FUN_0001a944`, per pixel `FUN_0001ab6e` and `FUN_0001aaae`) is ported as `KPEffectStripColor`: saturation to 0, or one step down in the alternate mode. It is the Greyscale effect in its normal mode, so the shell has no separate tool for it.

## Burlap
`RBurlap` slot 53 (`FUN_00015cf0`) is the same warp driver again; its mapping (`FUN_00015f34`) is `KPWarpBurlap`: x moves by (x mod m) cos(x mod m) and y by (y mod m) sin(y mod m) + n / 2, with m = 6 n (24 n in the alternate mode) on truncated 16-bit coordinates. The shell uses n = 2; the engine keeps n at `this + 0x1c8`.

## Bubbles
`RBubbles` slot 53 (`FUN_000158fc`) uses the warp driver with the mapping `FUN_00015b9a` (`KPWarpBubbles`): only y moves, by 4 n sin(y / n) cos(x / n); in the alternate mode p = 4 n and the shift is 4 p sin(y / p) cos(x / p). The shell uses n = 6 (the engine keeps n at `this + 0x1c8`).

## Spiral
`RSpiral` (`FUN_001391e8` start, `FUN_0013996e` per step, `FUN_00139284` polar offset, `FUN_001393a9` the CoreGraphics line, `FUN_00139820` the palettes) is read completely. On mouse down: angle 0, radius 1.5, centre and pen at the click. Each step moves the pen to centre + radius (cos angle, sin angle), strokes a round-capped line of the pen width from the old pen position in the colour at the current palette index, turns the angle by pi / 16 (to 0 once it has reached 2 pi) and grows the radius by 0.08 (Control held: 0.2; Shift held: 0.075 and the second palette). The colour index advances modulo 16 before drawing unless Option is held. Both palettes are 16 random colours (each channel `FUN_00018659(0, 255)`) made when the tool is created; the engine's step rate is not known, the shell steps at 60 Hz while the mouse is down.

## Scratchy pen
`RScratchyPen` (`FUN_00137a18` start, `FUN_00137a8a` per move) shakes each pointer position by a random -j...j on both axes (j is at `this + 0x3a`, default unknown; the shell uses 3) and draws a round-capped line of the pen width from the previous shaken position to the new one, in the brush colour, or in a random colour when Shift is held (`FUN_00218f3e(4)` is non-zero when the key is down, which also settles the reading used for Splat and Spiral). The shell's tool does the same.

## Garland
`RGarland` (`FUN_00130706`; the constructor `FUN_001306c8` sets the pen width to 2) draws, at every pointer position, eleven lines from the point to `point + r (cos a, sin a)`, with a drawn as a random integer 0...360 passed to cosf and sinf as radians, each line in a random colour; with Shift held (`FUN_00218f3e(4)` non-zero) all lines take the brush colour. Unlike `RScratchyPen` (Shift gives random colours) the key reads the other way round here. r is at `this + 0x3a` (unknown; the shell uses 20). Slot `FUN_001306a4` doubles three settings at `this + 0x3c`, `+ 0x3e`, `+ 0x40` for the alternate size.

## Whispy circle
`RWhispyCircle` (`FUN_00140056` setup, `FUN_0013ff78` ring, `FUN_001401d2` stamp) draws with OpenGL display lists and GLU disks: at each pointer position a ring of radius R = 10 s - 5 (s is the first float of the constructor's parameters) made of two disks, from R - 3 to R - 2 in the brush colour with each channel halved and inverted (`~(c >> 1)`) and from R - 1 to R in the brush colour, blended with (SRC_ALPHA, ONE_MINUS_SRC_ALPHA) at alpha 60 (25 with Shift held, which selects the second display list). The shell draws the same bands as stroked circles, with s taken from the brush size.

## Tri-spin
`RTriSpin` (`FUN_0013fbb6` stamp, `FUN_0013fb00` triangle, `FUN_0013fe3e` setup) stamps one OpenGL triangle with the corners (1, 1) red, (-1, -1) blue and (1, -1) yellow, smoothly shaded, at the pointer: translated there, turned by a global angle that grows by 6 degrees per stamp, scaled by s (2 s with Option held; s at `this + 0x3a`, unknown), blended with (SRC_ALPHA, ONE_MINUS_SRC_ALPHA) at alpha 0.3, 0.65 with Control held and 0.085 with Shift held. The shell rasterizes the same triangle itself.

## Particle system
`RParticle` (the `Particle` tool, 51 vtable slots) is a small emitter, reconstructed in `src/Engine/RParticleSystem` with a test: `FUN_0013583e` spawns a particle at the emitter origin with a direction from two random angles (`FUN_001356e2`: (-sin b cos a, cos a cos b, sin a)) times a random speed, a start and an end colour (each base + r * spread) and a lifetime, the per-step colour change being (end - start) / life; `FUN_00134ff4` moves each particle (position += velocity, velocity += gravity, colour += step, life - 1) and, when its life is over or its z is 0 or below, `FUN_00134ef0` clamps its colour to 0...1 and sets that pixel of the picture at (x, y) as 16-bit shorts; `FUN_00135bf2` spawns int(r * spread) + base particles per frame. r is rand / 2^31 - 0.5. The emitter's settings (origin, angles, speeds, colours, gravity, counts) come from the tool's setup (`FUN_00135d8a`: angles from the size setting, colours from the current colour) and are not recovered. `FUN_0013518e` draws the live particles as GL points, or as lines from their previous to their current position in a trail mode. The 19 movie tools may be built the same way (their names, Bubbles apart, are not in the tool table).

## The 19 "movie tools" are import categories, not tools
In the binary the names Balloons, Beetles, Rabbits, Fairygirls, Fires, Fishes, Flowers, Frogs, Bacteries, Mushrooms, Hearts, ColorWater, Things, Popcorn, Stars, Bossoms and Rollerguys follow the strings `Toons` and `Sounds` and precede `importLightboardDocumentAtURL:builder:` and the source path `.../IOEngine/Pad/Import/KPiTunesImportImplementation.mm`. They are content categories of the Pad (iPad Kid Pix) document importer, the keys the converter looks up when it reads a Pad document, not tools of the desktop engine; the desktop tool table (`RToolNames`, 141 entries) has none of them (apart from Bubbles, a warp effect that is ported). The earlier guess that they are produced by the particle classes is dropped. What remains of them is the Pad import code (`KPiTunesImportImplementation`, `KPXMLBufferWriter`), which has no desktop use.

## Pad document serialization (KPXMLBufferWriter)
`KPXMLBufferWriter` (`IOEngine/Pad/Serialization`, 0x001df0ab to 0x001df7fc) is ported in `src/Pad/KPXMLBufferWriter` with a test: an indenting libxml2 text writer into a memory buffer (XML 1.0, UTF-8, standalone yes; one-space indent; full end tags), with element helpers for strings (nil writes nothing), `%d`, `%u`, 0/1 booleans, `%f` doubles and versions (`compatibility << 16 | modification`) and attributes. It belongs to the Pad (iPad) document format, which is what the importer (`KPiTunesImportImplementation`) produces; the desktop `.kpx` and `.kpp` page and project files (UTIs `com.mackiev.kidpix.kpxpage` and `.kppproject`) are written by other code and there are no sample files in the disk image, so their layout is still unknown.

## Extrusion brush
`RExtrusionBrush` (slot `FUN_0012597e`; `FUN_0012563a` loads the pads) stamps an 8-bit pad mask in three passes over its rectangle: (1) a shadow at (+3, +3): each channel times 1 - mask * 0.0001968504 (at most 5 percent darker); (2) a highlight at (+1, +1), or (+2, +2) when the size index is above 2, only where the pixel lies in the upper left half of the pad plus two pixels, blending towards white by mask * 0.001968504; (3) the brush colour at the pad's own position with the weight mask * 0.003937008. The pads are `tBMP` resources 0x406 + size listed under the preference key `BrushPads`; the shell stamps a round soft-edged pad of half the brush size for all three passes (the engine seems to use two different pad bitmaps), spaced two pixels along the stroke.

## KPD3.cfg: the tool settings were in a file all along
`Contents/Resources/en.lproj/KPD3.cfg` is an INI file with the data file sets of each screen (`[BrushPads]` is `Data/Tools/Brushes.MHK`, `[TextureMaps]` `Data/Tools/TextureMaps.MHK`, `[CutPanel]` `Data/Tools/CutRgns.MHK`, ...) and, from line 143 on, a section per tool, named like the tool table (`RToolNames`), with the settings that `FUN_00128954` reads into the real brushes (`brushID` at `this + 0x182`, `spacing` 0x184, `spatter` 0x186, `densityBias` 0x188, `textureBias` 0x18a, `smearBias` 0x18c, `dryOutRate` 0x18e, `dryOutThreshold` 0x190, `oscillation` 0x192, `shadowOffset` 0x194, `shadowBias` 0x196, `glintOffset` 0x198, `glintBias` 0x19a; `FUN_0013b37c` reads `maxMovement` the same way). `[RealMediaSettings]` documents them: brushID is the resource ID of the pad bitmap, spacing the distance between pads (0: constant spray), spatter the amount of pad disintegration, densityBias the opacity bias (larger is more transparent), dryOutRate and dryOutThreshold how fast and how far the brush dries out, oscillation how far the pad varies from the centre, shadowOffset and shadowBias, glintOffset and glintBias. Known values: RealBrush brushID 1004, dryOutRate 100, dryOutThreshold 64, smearBias 2; Airbrush brushID 1001, spacing 0, densityBias 4, spatter 1, oscillation 2, shadowBias 7 (so the shell's airbrush now uses m = 1 and n = 4 instead of the earlier guesses); BristleBrush brushID 1022, spacing 1, densityBias 1, dryOutRate 20, smearBias 7, shadowBias 10; ExtrusionBrush brushID 1013; Marker 1010 (spacing 2), Crayon, Chalk; the 16 custom brushes and 10 voice brushes and the Touchless tools have their own sections.

## Brush pads (Data/Tools/Brushes.MHK)
`Brushes.MHK` holds 60 `tBMP` resources, ids 1001 to 1060, all 8-bit indexed without packing (u16 width, height, rowBytes, format 2, then the pixels from byte 8; rowBytes equals the width). The pixel value is the pad's coverage, mostly small values such as 0x10 for the round airbrush pads that build up over many overlapping stamps (the real brush blend uses coverage / density). Pads come in families of three sizes: the pad of a brush is the resource brushID + size index (1001 to 1003 round pads of 12, 19 and 29 pixels; 1004 to 1006 the RealBrush pads of 17, 21 and 35; 1013 to 1015 the extrusion pads), which matches the check `size index > 2` in `RExtrusionBrush`. `src/Effects/KPPads` reads them (tested with `KP3D_BRUSHES` pointing at the file; the Data folder is inside the app's Resources, not on the disk image, so the shell would need the user's installed copy or the extracted payload). The shell's brushes still use synthetic round pads, because the stamping rate that makes the small coverages add up is not known; `FUN_0012563a` loads `tBMP` 0x406 + size (1030 and up) as a second pad for the extrusion highlight.

## Custom brushes and voice brushes
Each `CustomBrushN` section of `KPD3.cfg` names a pad (`brushID`: 1052, 1058, 1016, 1028, 1031, 1022, 1004, 1007, 1019, 1010, 1013, 1055, 1034, 1013, 1001, 1022 for 1 to 16) and the real-brush settings that distinguish it (spacing between pads, spatter, oscillation, shadow and glint offsets and biases, dry-out rate and threshold, density bias); `CustomVoiceBrushN` (1 to 10) add `amplitudeBias` and `frequencyBias` and take the microphone level as input (oscillation up to 100), and `Touchless1` to `10` are the hands-free variants. `src/Effects/KPConfig` parses the file (case-insensitive keys, tabs, `;` and `//` comments; the real file spells `densitybias` both ways), with a test against the real file when `KP3D_CFG` is set. What the shell still lacks to draw them is the stamping rate that makes the pads' small coverages add up and the exact shadow and glint passes of the real brush (`FUN_001297a8`, 414 lines, not read).

## The real brush stamp and the shell's custom brushes
`FUN_001297a8` (slot of `RRealBrush`, read in full) lays a pad down in up to three passes: first the shadow (offset by +shadowOffset in x and y; hook slot 54 gives black; blend mode 1 with the denominator 254 * shadowBias), then the glint (offset by -glintOffset; hook 55 gives white; mode 2; 254 * glintBias), then the paint at the pad's own position (hook 53 gives the brush colour; mode 0; denominator from slot 63: 254 times densityBias, or 254 for 0). A pixel is only touched when the pad coverage is not 0 and slot 64 passes (a random 0...spatter equal to 0). The blend is `FUN_0012a9cc` (ported earlier). `src/Effects/KPRealBrush` implements exactly that with a test; `KPRealBrushSettingsFromConfig` reads a tool's section from `KPD3.cfg`. The shell's "Custom brush" button steps through the 16 custom brushes using `KP3D_RESOURCES` (the app's `Contents/Resources`): pad = brushID + size index (the shell picks the index from the brush size), spacing as the distance between stamps in pixels (0 or 1: every pixel), oscillation as a random shift of up to that many pixels. Not ported from `RRealBrush`: the dry-out (`dryOutRate`, `dryOutThreshold`), the smear and texture biases, and the voice brushes (they read the microphone level).

`FUN_00129368` (the real brush constructor) gives the defaults a tool section inherits when it leaves a key out: brushID 1001, spacing 1, spatter 0, densityBias 1, textureBias 1, smearBias 0, dryOutRate 0, dryOutThreshold 0, oscillation 0, shadow and glint offsets and biases 0, with the pad resource at `brushID - 1 + size` for the size 1 to 3 (`FUN_0012a5d2`, which also stores the state of the Option key at `this + 0x17c`, the flag that inverts the texture in the blend). `KPRealBrushSettingsFromConfig` now uses these defaults.

Dry-out (`FUN_00127f16`, slot 19 of `RRealBrush`): while painting, a counter (`this + 0x580`) counts the touched pixels; when it is a multiple of `dryOutRate` and the pixel's pad coverage is above `dryOutThreshold`, the coverage drops by 1, so the pad wears away as the stroke goes on (the pad is reloaded at the start of each stroke, `FUN_0012a5d2`). `KPRealBrushStamp` does this to the pad it is given, and the shell's custom brushes restore their pads at each mouse down. The same function blends the stamp with the picture by `coverage / 254` and a second pass with the factors at `this + 0x590` and `+ 0x5a0` (the smear), which is not ported.

Marker (`KPD3.cfg` brushID 1010, spacing 2, densityBias 1), Crayon (brushID 1001) and Chalk (brushID 1001, densityBias 3, spatter 1, spacing 5) are real brushes with their own sections, so the shell draws them with the same stamp as the custom brushes (`KPRealBrush`) when `KP3D_RESOURCES` points at the original app's Resources folder, and not at all without it. Crayon and Chalk probably also use the texture maps (`textureBias`), which is not ported.

## 8-way mirror
`R8WayMirror` (`FUN_00119fee` setup, `FUN_0011a04e` per move) keeps eight pen positions that move by the pen's movement (dx, dy) transformed by the eight symmetries of the square, in this order: (dx, dy), (-dx, dy), (-dy, dx), (-dy, -dx), (-dx, -dy), (dx, -dy), (dy, -dx), (dy, dx); each draws a line in the brush colour (`this + 0x4a`). The shell takes the first click as the centre and does the same (pen width a quarter of the brush size, a guess).

## Color tile
`RColorTile` (`FUN_0011bb30` setup, `FUN_0011bbc2` stamp, `FUN_0011be60` places the tile inside the picture rectangle, `FUN_00120482` snaps to the tile region) lays a rectangle over the picture with `glBlendFunc(GL_ONE, dst)` and `glColor4ub(brush colour, alpha)`: alpha 100 when the colour's channels add up to less than 450 (0x1c2), else 207 (-0x31 as a byte); 10 less with Control (2) held; the destination factor is `GL_ONE_MINUS_SRC_ALPHA` or, with Shift (4) held, `GL_ONE_MINUS_SRC_COLOR`. The tile's size comes from an object the engine keeps (`this + 0xf0`, built by `FUN_00120452`) that was not read; the shell uses a 24 pixel grid cell.

## Bricks
`RBricks` (`FUN_0011abac` start, `FUN_0011aeb8` reads the brick size from the first bitmap, `FUN_0011ad72` stamps, `FUN_0011acaa` the grid, `FUN_0011af92` loads the bitmaps through `FUN_0014e90e`, tBMP ids `0xe1d` to `0xe22` = 3613 to 3618 of `en.lproj/Data/Tools/Icons.MHK`, six 40 x 20 bitmaps of raw 32-bit ARGB). The first click is the origin of a grid of 40 x 20 cells; every other row is shifted left by half a brick (`FUN_0011b148`: not with Shift held); when the pointer enters a new cell a random one of the six bitmaps is laid there (`FUN_00018659(0, 5)`). The shell does the same when `KP3D_RESOURCES` is set. `RLog`, `RWindow`, `RDoor` and `RRoof` share these hooks (slots 49 to 51 return the first and last resource ids and the row shift) and differ in constants and probably in the bitmaps; not ported yet.

## Log tool (RLog)

RLog shares RBricks' grid (FUN_0011acaa) and stamp (FUN_0011ad72). Its slots 49/50 return tBMP 3606 and 3612 (seven 40 x 20 ARGB bitmaps in `en.lproj/Data/Tools/Icons.MHK`), and slot 51 (FUN_0011b042) returns 0, so alternate rows are not shifted by half a log. Shell: `KPToolLog`, segment "Log".

## Door tools (RDoor, RDoorPlain)

Dragged over a rectangle. RDoor: FUN_0011f674 fills a gradient (255,255,207 at the top to white at the bottom); FUN_0011f7e6 tiles the panel bitmap (tBMP 3600, 19 x 24) in a grid with 2 pixel gaps (columns `(W-18)/(w+2)`, rows `(H-40)/(h+2)`, centred, first row 10 below the top) and puts the knob (tBMP 3601, 8 x 25) 2 pixels from the right edge at mid height. RDoorPlain: flat colour 204,102,51 (slot 51), FUN_0011fc00 lays rows of the panels tBMP 3602/3603/3604 (25 wide, 25/39/49 high) in turn, 8 pixel gaps, until a row would reach within 20 of the bottom. Shell: `KPToolDoor`, `KPToolDoorPlain`, segments "Door", "Door 2".

## Window and Roof tools (RWindow, RRoof)

Both are dragged over a rectangle. RWindow (FUN_001406f0 builds a 32-bit GWorld from tBMP 0xe15 = 3605, a 613 x 613 wooden window frame with transparent panes) draws that frame scaled into the rectangle. RRoof (FUN_00137280 loads tBMP 0xce4 = 3300, a 64 x 32 tile, as a repeating GL texture; FUN_00137528 draws) fills the trapezoid whose top edge is inset by a quarter of the width on each side with the tile repeated from the rectangle's top left corner, and outlines it in black. Both live in `en.lproj/Data/Tools/Icons.MHK`. Shell: `KPToolWindow`, `KPToolRoof`, segments "Window", "Roof" (62 segments). The shell scales the frame with high-quality interpolation and orients the roof with the long edge at the bottom (QuickDraw top-down coordinates are not preserved), which was not verified against the original.

## Outlined shapes (modifier tools, shell version)

The tool table lists outlined and filled squares, circles and polygons among the modifier tools (103 to 114). Their engine code was not read; the shell adds the outlined square and circle as dragged shapes in the brush colour with the brush width as line width ("Box", "Oval"; 64 segments). Also read this session, not ported: `RDrippy` is a RealBrush-family class (slots 48 and up load `TextureMaps` and `BrushPads` tBMPs into GWorlds at +0x14c and +0x148 and index the texture by the pointer position modulo its size, FUN_0012874c); the per-pixel drip code was not traced. The screen transition classes have no RTTI names other than `RDFirecracker`.

## Poly (RPoly, shell version)

`RPoly` (slots FUN_001363b2 start, FUN_00136412 drag, FUN_00136614 mouse down, FUN_00136494 end) keeps a vertex list in an embedded object at +0x114 (FUN_00141cc8 appends a point, at most 1000, and grows its bounding rectangle; FUN_00141b1c resets; FUN_00141bb0 recomputes the bounds; FUN_00141c48 offsets all points). A point is also added when more than 1000 ticks passed since the last one. The fill itself is `RFilledPoly` (edge table/list classes), which was not read. The shell records the pointer path and, when the stroke ends (`finishPoly`), closes it and fills it in the brush colour ("Poly", 65 segments); no live preview.

## Tree (RTree)

Mouse-down handler FUN_0013f7fe, recursion FUN_0013f3bc, random range FUN_0013f2ca = FUN_00018659. A click draws a trunk up from the pointer of height h (18 to 22; 25 to 31 with Option; 21 to 25 with Shift, which also picks a random colour per limb, FUN_00218f3e(4)) with width (h + h/2) / 7 (at least 1); then FUN_0013f3bc(x, y - h, len = h, angle 270, spread = random 5 to 30, stop length 10, factor 0.9): two limbs leave (x, y) at angles `angle - spread` and `angle + spread` (degrees times 0.01745), each of length `len` plus a random -5 to 5 on every end coordinate, drawn as lines of width len / 7; when `(int)(len * 0.9) > 10` both limbs branch again with the new length, the left one at `angle - spread - random(-20, 20)`, the right one at `angle + spread`. Shell: `KPToolTree`, "Tree" (66 segments); a drag does nothing. Control (2) is checked for a quirk with the click timer (`+0xf2`) that is not reproduced.

## DotToDot (RDotToDot)

Mouse down FUN_001200c4 resets the counter (+0x30) to 1 and takes the colour from the event; FUN_0011ff8e starts the point list (FUN_00141cc8 appends, as in RPoly); FUN_0012014c draws each dot when the "ready" flag (+0x32, set again by FUN_0012040c on each pointer event) is on: a 5 x 5 oval (rect x/y -2..+2) in the brush colour, and the number (`%d`, counter++) in the rectangle (x - 2, y - 2) to (x + 22, y + 22) in the same colour, then the polyline is refreshed (FUN_00141d58). Shell: "Dot2Dot" (67 segments), a dot and a 12 point bold number for the click and for every pointer position at least 10 pixels from the last dot; the engine's text size and justification (flags 0x22) are not known, and the line between dots is not drawn.

## ABC (RABC)

`FUN_0011a510` (start) takes the string typed in the ABC text dialog (`RABCTextDlg`, kept in the app's preferences object, converted to UTF-16 and stored at +0xf4 with its length at +0xf2), starts at its first letter; `FUN_0011a428` makes the font "Jester" at the brush size (`+0.5`, rounded) and reads its ascent/descent (+0x304/+0x306); `FUN_0011a6f2` draws the current letter at the pointer in the brush colour (letters in the range 0x590 to 0x6ff, Hebrew and Arabic, are drawn 10 wider and 3 taller), advances the index (wrapping at the string length) and calls slot 22 with the point. Shell: "ABC" (68 segments), `abcText` (default "ABC", `KP3D_ABC_TEXT` at launch; the engine's dialog is not ported), Marker Felt at 4 times the brush size instead of Jester, a letter at the click and the next after the pointer has moved by the previous letter's width.

## Screen transitions (shell version) and unread tool classes

The tool table names sixteen transitions (122 to 137), but no RTTI class carries their names except `RDFirecracker`; `RTransition` (vtable 0x34be08, 5 slots; FUN_000cbd8c setup, FUN_000cc016 state machine with states 0x40000, 0x100000, 0x200000, 0x410000, 0x800000) is the slide show's page transition and does not draw the effects. The shell therefore has its own two: `Fade` (alpha times 1 - t) and `Wipe` (cleared from the left edge), run over one second by `runTransition:duration:` (buttons "Fade", "Wipe"); both leave the picture empty.

Read this session and not ported: `RMadonna` (four polyline objects, one per side of a square around the click, each in a random colour, the side facing the pointer's main direction extended through FUN_00141d58; the polyline renderer was not read), `RCurve` (a modifier wrapping another tool at +0x114 and drawing it along a Bezier whose control points come from the later drags; slots 0x11cdc0/0x11d132), `RMarchingAnts`, the cut tools (`RCutSquare`, `RCutCircle`, `RCutPoly`, `RCutFree`), `RParticle` (51 slots).

## Cut tools (shell version)

`RCutSquare` and `RCutCircle` (modifier group) were not read. The shell's "Cut box" and "Cut oval" (70 segments) lift the picture inside a dragged box or ellipse out of the canvas (leaving it empty) and put the piece down centred on the next click.

## Madonna (RMadonna) and the polyline object

The polyline object shared by RPoly, RDotToDot and RMadonna (FUN_00141cc8 append, FUN_00141b52 push, FUN_00141b86 pop, FUN_00141aa8 set colour and width, FUN_00141d58 draw) renders through a CGBitmapContext on the port's pixels with its colour, round caps and joins and its line width; with 3 or more points and mode 0 it fills the path even-odd (`CGContextEOFillPath`), otherwise it strokes (fewer than 3 points always strokes). RPoly's fill is therefore even-odd (the shell now uses that). RMadonna (mouse down FUN_00132e74): four polylines, the corners of a square of half-size r (+0x3a, the brush size) around the click, one per side, each in a random colour; each pointer event (FUN_00132d0c) adds the pointer to the side chosen by the pointer's main direction from the click, draws it (a filled triangle, side corners plus pointer) and removes the point again. Shell: "Madona" (71 segments). The reference point at +0x104/+0x106 is taken to be the click.

## Particle tool (RParticle): the emitter settings

The constructor `FUN_00135242` fills the emitter embedded at +0x108: origin (400, 300, 150), azimuth 0 + 2 pi r, elevation pi/2 + 15 degrees r, speed 3 + 1 r, at most 1000 particles, 10 + int(5 r) spawned per frame, life 60 + 15 r, start colour 0 (spread 0), end colour 0 (spread 0.1), gravity (0, 0, -0.1). Mouse down `FUN_00135d8a` sets the elevation spread to the size setting in radians (size * pi / 180), the start colour to 1 - brush colour and the end colour to the brush colour (channels / 255), the origin x and y to the click, and spawns the first batch. The shell tool "Particle" (72 segments) runs `RParticleSystem` from a 60 Hz timer (a frame, i.e. spawns plus a step, while the mouse is down, then plain steps until the last particle has landed), moves the origin with the pointer and writes each dying particle's colour into its pixel. The brush size is used as the size setting in degrees; where the engine reads the size setting from was not checked.

## Build note

`tools/mkbundle.sh` had been committed empty since 0865066, so `sh tools/mkbundle.sh` silently rebuilt nothing and the click test ran against the app built before that commit; the unit tests (`tests/canvas_test.m` and the others) were not affected. The script is restored (0186f54) with the newer sources, and the click test was rerun on arm64 and x86_64 against the rebuilt app (0 problems, 72 segments).

## Cut free (shell version)

`RCutFree` and `RCutPoly` were not read. "Cut free" (73 segments) records the pointer path like Poly, and when the stroke ends lifts the picture inside the closed path (even-odd) out of the canvas; a click puts the piece down centred, as with Cut box and Cut oval.

## Curve (RCurve)

A modifier that wraps another tool (+0x114) and draws it along a curve in two drags: `FUN_0011ccbe` (the release handlers, slots 0x11d29a and 0x11d270): on the first release it stores the end point (+0x128/+0x12c) and sets the flag at +0x13c, on the next it clears the flag and finishes; `FUN_0011cdc0` (mouse move) draws the preview, with the pointer as control point (+0x130/+0x134) in phase two; `FUN_0011cbb4` turns start, end, control and a flatness threshold (+0x138) into tangents 0.75 (control - end point) and `FUN_0011c934` subdivides recursively (halving, tangents times 0.25) until the tangents are below the threshold, then calls the wrapped tool's line slot (0x50) for each piece. Shell: "Curve" (74 segments), a quadratic Bezier through the two ends with the second drag's release as control point, brush colour and width; no preview and no wrapped tool.

## Text tool (RText, shell version)

`RText`'s mouse down (`FUN_0013ae70`) only posts an event (0xeb) with the click point to the document, which opens an editable text object in `RTextEditFrame` (70 slots, not read). The shell's "Text" (75 segments) puts the `abcText` string (default "Text") down at the click in the brush colour, size 4 times the brush size; there is no editing.

## Voice brushes (shell version)

`KPD3.cfg` has `CustomVoiceBrush1` to `CustomVoiceBrush10` (spacing 0, oscillation 100 down to 48 and lower, amplitudeBias 100 to 144, frequencyBias 1256), plus `VoiceBrush` (oscillation 60, amplitudeBias 100, frequencyBias 300) and `SimpleVoiceBrush`. The engine takes the microphone's level and frequency (the two bias settings scale them) to drive the stamp's size and oscillation; that needs audio input, which the shell does not use. The "Voice brush" button steps through the ten sections and paints with them through the same real brush stamp as the custom brushes, with the settings' fixed oscillation and without the microphone.

## Touchless brushes (shell version)

`RTouchless1` to `RTouchless10` use `KPD3.cfg` sections `[Touchless1]` to `[Touchless10]`: a real brush (brushID 1001, oscillation 100/48/..., amplitudeBias, frequencyBias, wrap, gravityBias 30, gravityTime 80, gravityRange 1, acceleratonBias 10, dampBias 1). The engine's motion code was not read. The "Touchless" button (the tool list has 78 segments) steps through the ten sections; a click starts the pad drifting for 3 seconds with random acceleration, a downward pull and 1 percent damping, wrapping at the edges. The numbers other than those named are the shell's own.

## Texture maps in the real brush

`FUN_0012a9cc` (the real brush blend, `RDrippy` slot 66, shared by `RRealBrush`) has an optional texture argument: with a texture byte t at the pixel (inverted, 255 - t, when the flag at +0x17c is set; that flag is the Option key's state, see `FUN_0012a5d2`) the paint factor is `(coverage + t * textureBias) / (d + 254)` instead of `coverage / d` (shadow and glint passes, modes 1 and 2, never use it). `FUN_00129696` selects the texture from the preference at +0xdc as tBMP `0x300c + index` = 12300 + index in `Data/Tools/TextureMaps.MHK` (21 bitmaps of 720 x 542, 8-bit, rowBytes 720); `FUN_0012874c` finds the byte for a pixel from its offsets inside a stroke rectangle modulo the texture's size. `KPRealBrushSetTexture` implements the factor (texture looked up at x mod width, y mod height of the picture pixel; factor clamped to 1) with a test, and the shell's "Texture" button steps through the 20 textures (then none) for the custom, voice, touchless, Marker, Crayon and Chalk brushes; Option inverts it. The engine's offset into the texture (`FUN_0012874c`: relative to a stroke rectangle at +0x138/+0x13a with sizes +0x178/+0x17a) was not applied; `RDrippy` itself (the drip behaviour on top of this, slots 64 and 65: `FUN_00129184` a 1 in n chance, `FUN_00129090` a random offset inside a circle of radius `+0x192 * +0x15c`) is not ported as its own tool.

## Drippy (RDrippy)

The `[Drippy]` section is just `brushID = 1013` (the spacing, shadow and glint lines are commented out), so with the constructor defaults it is a real brush with the pads 1013 to 1015 (the extrusion pads), spacing 1, no spatter. Its drip hooks are `FUN_00129184` (paint a pixel when a random 0...spatter is 0) and `FUN_00129090` (an offset drawn inside a circle of radius oscillation times a factor at +0x15c; angle `random() % 360` degrees); with the section's defaults (spatter 0, oscillation 0) both do nothing. The shell's "Drippy" (78 segments) is therefore the real brush stamp with that section.

### Transitions: all sixteen (shell versions)

The shell now has all sixteen of the tool table's transitions behind one "Transition" button, which steps through them and names the next one: Fade, WipeRight, ClockFace, IrisHeart, IrisStar, Windmill, SquareSpiral, Waterfall, Vanish, MarchingAnts, Firecracker, PageTear, Engulf, Implode, Explode, Kaleidoscope (`KPTransition`, `setTransitionProgress:kind:`). They are drawn from what the names say, not from the engine's code, which was not found. `tests/canvas_test.m` checks each is the whole picture at 0, partly gone halfway and empty at 1.

### Voice brushes follow the microphone (shell version)

`CustomVoiceBrush1` to `10` now take the microphone's loudness. `main.m` runs an `AVAudioEngine` input tap only while a voice brush is the tool in hand (the canvas tells it through `voiceInputHandler`), maps the RMS level from -50...-10 dB to 0...1 with a slow fall and sets `canvas.voiceLevel`; the section's `amplitudeBias` (percent) scales it. The shell's mapping: the pad is 0.4 to 1.6 times the brush size and the section's `oscillation` is multiplied by the level. The engine's own mapping, and the use of `frequencyBias` (pitch), were not read and are not done. Without permission or a microphone the level stays negative and the brushes paint with their fixed settings as before. The bundle's `Info.plist` gets `NSMicrophoneUsageDescription` from `tools/mkbundle.sh`.

## RTool base class (reconstructed slots)

`Rembrandt::RTool` (vtable 0x3550c8, 48 slots; every brush and drawing tool derives from it) is being reconstructed in `src/Engine/RToolBase.{h,c}` with `tests/rtoolbase_test.c`. The engine's own namespace is `Rembrandt`; its other core classes by vtable size are `RRealBrush` 69 slots (the custom, wacky and effect brushes derive from it at 69 to 78), `RCanvas` 23, `RPage` 4, `RPageData` 4, `RPageObject` 21, `RToolMgr` 10, `UndoManager` 5, `RDocument` 2, `RStampEditor` 30, the panels (`RToolPanel` 31, `RBrushSubPanel` 37, `RStampPanel` 45, `RToonsPanel` 57) and about 25 undo record classes. The app also statically links its own QuickDraw-like graphics code (regions are handles tagged 'RGN ', FUN_00241d67 and neighbours), so the engine port includes that layer: the QuickDraw shim in `src/QuickDraw` is meant to stand in for it.

Done, read in full and tested: slot 0 FUN_0013b1c6 (pen sizes 5, 10, 20 at +0x3c), slot 8 FUN_0013b12a (stroke start: five settings to +0x44, size index = first setting - 1), slot 9 FUN_0013b0f8 (point to segment), slot 13 FUN_0013b1e0 (size index below 3 to slot 37), slot 19 FUN_0013b0f2 (empty segment hook), slot 20 FUN_0013b6be (the Bresenham stroke walk: calls the segment hook whenever the major axis has advanced `spacing` (+0x60), then once for the rest; the shell's `strokeFrom:to:` does its own stepping), slot 21 FUN_0013df30 (recentre the rectangle at +0x64), slot 37 FUN_0013b66e (pen size, scaled and rounded up), FUN_0013b262 (grow the dirty rectangle by the tool's rectangle and a pixel), and slot 25 FUN_0013b416 (`RToolBaseLoadSoundSettings`: the tool's `[<Name>Snd]` section of KPD3.cfg, `continuous` at +0x80 and `lingers` at +0x82 read as yes/no words by a case-insensitive prefix match (FUN_00242d9a, now `KPConfigGetBool`), then 14 sound ids at +0x86 (startSoundID, stopSoundID, loopSoundID, specialFxID, directionNorth/East/South/West, fastSound, cruiseSound, slowSound, bigSound, mediumSound, smallSound), a sound object (+0xa4) made for each nonzero one; over the real file 128 of the 140 tool names have such a section, 22 are continuous and 234 ids are set; Touchless2 to 10 and Vanish have none). Also slot 1 FUN_0013b37c (`maxMovement` from the tool's own section into +0x24; the real KPD3.cfg has none, so it stays 0) and slot 12 FUN_0013cb4a (a point that differs from the last one, kept at +0x20 and +0x22, goes to slot 9). Also the region slots: FUN_0013ba52 (`RToolBaseSetRegion`: the tool keeps a copy of a region at +0x18, SetEmptyRgn first (FUN_00244492), its bounds cached at +0x6c to +0x72 as top, left, bottom, right; a missing source fails and disposes it), slot 7 FUN_0013b642 (a copy of that region), slot 5 FUN_0013cf48 (setup: sizes, owner at +0x10, region, second region at +0x1c, prepare when not prepared, then the sound and movement settings for the tool's id; 0x378 or 0x379 on failure) and slot 6 FUN_0013bade (the same from a rectangle). Also slot 24 FUN_0013bdc8 (`RToolBaseUpdateSounds`, the sounds that go with a moving point: the 14 sound objects at +0xa4 are indexed as the config keys, so +0xa4 start, +0xa8 stop, +0xac loop, +0xb4 north, +0xb8 east, +0xbc south, +0xc0 west; the stop sound is stopped when playing; a start sound still playing ends the call; a `continuous` tool keeps its loop playing, any other starts it when the point moves and stops it after more than 50 ticks without movement (+0x84 notes that); the step is kept at +0xdc and +0xe0 and the larger axis picks the direction sound, stopping the other three, noted at +0xe4 (east 5, west 7) and +0xe8 (north 4, south 6); two static tick counters are shared by all tools). Also slot 22 FUN_0013c3ee (`RToolBaseStartSound`: quieten the loop and special sounds, then play the start sound; a missing app sound switch counts as on here) and slot 23 FUN_0013c2d6 (`RToolBaseStopSounds`: unless the tool lingers, stop every sound, the special one unconditionally, then play the stop sound if the switch exists and is on). Left: slots 2 to 4, 10, 11, 14 to 18, 26 to 36, 38 to 47 (the large ones are 24 with 150 lines, 38 with 472 and 40 with 194).

## RRealBrush's own slots (48 to 68), read and mapped

All 21 slots after the 48 inherited from `RTool` (the brush subclasses add up to 10 more). Already ported in the shell: 66 FUN_0012a9cc (the blend, `KPRealBrush.c`), 67 FUN_00129696 and 68 FUN_001295e4's neighbours (the stamp, see above), FUN_001297a8 (the three passes), 58 FUN_0012874c, 64 FUN_00129184 and 65 FUN_00129090 (the drip hooks, no-ops with the default section), and the constructor FUN_00129368.

- 48 FUN_0012894e and 52 FUN_00128948 and 62 FUN_00128876: empty.
- 49 FUN_00128d28: loads tBMP `id` from the "TextureMaps" file into an 8-bit offscreen world (+0x14c) the size of the rectangle at +0x138...+0x13e, size kept at +0x178 and +0x17a. The shell's `selectTexture:` does this (ids 12300 + n).
- 50 FUN_0012a712: loads a brush pad, tBMP `id` of the "BrushPads" file, into an 8-bit offscreen world (+0x148); the pad's size at +0x3a is the larger of its width and height (it must be above 0). The shell's `KPPads` does this.
- 51 FUN_00127e80: sets the brush up (FUN_001288b2) then calls slot 68 (+0x110) with the current colour.
- 53 FUN_0012861a: the paint colour: the application's colour (global PTR_DAT_003840c4) as three bytes. 54 FUN_00128648: black. 55 FUN_00128660: white (the shadow and glint colours).
- 56 FUN_00128678 and 57 FUN_001286d2 and 59 FUN_001287f6: the address of a pixel map's first row (the base address, moved to the last row's start when the row size is negative: base + (bottom - top + 1) * rowBytes) and, for 57, of the pixel (x, y) in it (y * rowBytes + 4 * x); the row size and address are kept at +0x100 to +0x10c. The shell works on its own bitmap and does not need them.
- 60 FUN_00128832 and 61 FUN_00128854: return two pairs of 16-bit values, +0x122 and +0x126, and +0x120 and +0x124 (the two corners of the brush's working rectangle).
- 63 FUN_0012887c: the blend divisor `d`: 254, or 254 times the field at +0x188 when that is not zero.
- 68 FUN_001295e4: replaces the offscreen world at +0x150 by a new 32-bit square the size of the pen (+0x3a) filled with the colour it is given.

The brush's own parts that are not in the shell: nothing is missing from the three passes; what the engine has and the shell does not is the offscreen worlds around them (the pad, texture and colour squares), because the shell stamps straight onto its bitmap.

## RPage, RPageData and the limits of the vtable route

`RPage` (vtable 0x34b7b8) and `RPageData` (0x34b7d0) have four slots each and every one is a constructor-side or teardown function: slots 0 and 1 are the two-step destructors, FUN_000b99d0 (RPage: releases its entry in a global list at 0x371824, then FUN_001871f4 and FUN_0014cdcf) and FUN_000b8330 / FUN_000b8bc8 (RPageData: releases the movie task (code 'tMOV'), the object at +0x290 (index 0xa4), the two layer objects at +0x70 and +0x74, the object at +0x2ac, the one at +4, and the sub-structures at +8, +0x14, +0x20, +0x2c, +0x294 with FUN_000bff7a, FUN_001ae77a and FUN_0000a68c). The page's real work (its bitmap, its objects, how a stroke reaches it) is in non-virtual member functions that a vtable does not list, so the vtable route stops being useful for the page classes. To go on, find their callers: the tool classes call the page through `RToolMgr`'s message codes (see RToolMgr.h), so tracing `tclk`, `tulk` and `tfst` from FUN_0013e5d8 into the page's functions is the next step, as is the `RCanvas` vtable (23 slots from FUN_00035be0, which has real event-handling code).

## RCanvas (vtable 0x34... from FUN_00035be0, 23 slots)

Read: the small slots are glue to the application singleton (PTR_DAT_003840cc, FUN_0000db5e) and the current page; slot 4 FUN_00034010 stores a value at +0x7c, slot 7 returns 0, slots 5 and 6 forward to FUN_0003ae8c, slot 3 FUN_00033ff0 calls slot 21 (+0x54) when its argument is 0, slots 12 and 13 add and remove the canvas in a global list at 0x3717f4. The slot that matters is **slot 14, FUN_0003af76 (1,540 lines): the canvas's menu command handler**, whose last part is a switch on the command id at message +0x20 that imports things into the picture through FUN_00039276 (generic file import: kind, file, type) and FUN_000aa668 (asks the user for the file; the number before the last four arguments is the kind):

| command | what | kind | notes |
| --- | --- | --- | --- |
| 0x6f | a 3D toon (`t3DA`) | 6 | only when the current object is a 3D toon page object (FUN_0005922c with 't3DA'); then FUN_00039676 |
| 0x70 | a picture | 8 | |
| 0x71 | a movie (`tMOV`) | 7 | only on a movie page object; a file over 0x9000000 bytes (144 MiB) is refused with FileStrings "CantImportFile_TooBigResource" |
| 0x73 | a sound or sticker kind | 5 | via FUN_00038072 |
| 0x79 | from iTunes (the 'RMAP' record) | 7 | FileStrings "CantImportFromITunes_LibraryIsMissing", and "iTunesNotFound" offers to open com.apple.iTunes |
| 0x7a | from iPhoto | 5, 6, 7 or 8 by what the iPhoto picker returns | "CantImportFromIPhoto_LibraryIsMissing" / "iPhotoNotFound" (com.apple.iPhoto) |
| 0x86 | another kind | 9 | |

The resource type codes the rest of the function tests for are `tBMP` (picture), `tMOV` (movie), `t3DA` (3D toon), `tSWF` and `tSWA` (Flash), `tWAV` (sound) and `tTXT` (text); `tclk` and `tulk` are the tool click and release messages the manager forwards, and 'hook', 'pach', 'crap' and 'caap' are private message codes. None of this is needed by the shell, which opens its libraries itself (`KP3D_LIBRARIES`) and has no import commands; it is the map for an import feature (Photos and Music import are what the Deluxe 3X port has).

## Blur brush (RBlurBrush slot 19, FUN_00121e00), ported

The engine's blur is not a circle: it stamps the brush pad (`[BlurBrush]` is only `brushID = 1001`, the round pads) and, for each pixel the pad covers, blends that pixel toward the average of its 3x3 neighbourhood by the pad's coverage m: `out = avg * (m/255) + pixel * (1 - m/255)` per channel, + 0.5 and clamped (the sum is multiplied by `(m/255)/9`, the pixel by `1 - m/255`, in float). The neighbours come from a copy of the picture taken before the stamp (a pad-sized temporary at +0x19c is copied in, worked on, and copied back with CopyBits), so a stamp does not smear into itself; the loops stop one pixel inside the picture, so its outermost row and column are never blurred; and since every step of the stroke stamps again (the real brush's spacing of 1), the blur is progressive. The original writes alpha 0xff because its pictures are opaque. `src/Effects/KPBlurBrush.{h,c}` has it with `tests/blurbrush_test.c`; `KPCanvasView` uses it for the Blur tool when KP3D_RESOURCES gives it the pads (loaded on first use, `loadBlurPads`) and keeps the shell's circular 3x3 blur otherwise. `canvas_test` checks over a black and white edge that the step falls from 1.0 to about 0.36 and then 0.25 with the next passes and that pixels far from the stroke do not change.


## Ported pen tools (Leaky pen, Looping line, Bristle, Smear, Extrusion)
`RLeakyPen` slot 19 (`FUN_00131ef6`) is not a drip: each stamp adds 0.5 (`this + 0xfc`) to a radius that starts at the pen size (`this + 0x3a`, set by slots 8 and 9) and fills an ellipse of x radius r and y radius 0.8 r in the pen colour at the point (`this + 0xf0` is set to 40; the shell uses it as the radius cap, which is a guess). `RLoopingLine` slot 19 (`FUN_00132774`) puts the pen point at the pointer plus size times (cos, sin) of an angle (`this + 0xf0`, 0 at the start) that grows by `this + 0xf4` per stamp (0.4 for tool 30, LoopingLine; 3.0 otherwise, tool 31, LoopingLine2: the shell's "Loops 2") and joins the old and new points with a line 2 pixels wide (`this + 0x30`); with the Shift key held (`FUN_00218f3e(4)` reads key 0x38; 1, 2 and 8 are Control, Command and Option) the colour is random per stamp, which the shell does too. The shell's Bristle uses the real-brush path with `[BristleBrush]` when the resources exist. Smear is `src/Effects/KPSmearBrush`, Extrusion `src/Effects/KPExtrusionBrush` (pads 1013 + size and glint pads 1028 + size, i.e. 0x406 + size with the engine size running 2 to 4: 15, 19 and 25 pixels beside the pads 12, 19 and 26, and the glint is moved 2 pixels instead of 1 for sizes above 2).

## Gradient fill
`RGradientFill` is table driven. The `grad` resource 21300 of `en.lproj/Data/Tools/Tp.MHK` lists the gradients (u16 type, u16 stop count, per stop u16 position 0...100 and an RGBA colour; the first 48 are the picker's swatches, the `tBMP` resources 21300 + index, `FUN_001316b0` subtracting 0x5334). Type 2 fills left to right, 1 top to bottom, 0 is radial. For the linear ones `FUN_001312b0` draws quad strips between the stops over the whole picture, the stop positions warped by where the pointer is (fraction f across the picture: p <= 50 goes to p * 2 f, p above 50 to p * (2 - 2 f) + (4 f - 2) * 50, cut at the first stop past 100), so dragging moves the middle of the gradient. The radial one (`FUN_001310c8`, `FUN_00130f9a`, `FUN_00130dba`) has rings of 36 points: the outer radius is the distance to the corner plus 2 from the picture's centre (`this + 0x950`), a stop at p is a circle of radius p / 100 times that, whose centre is pulled toward the pointer by (1 - p / 100), the first stop being a fan at the pointer. That is a Core Graphics radial gradient from (pointer, radius 0) to (centre, radius R). `src/Effects/KPGradient` reads the table, the canvas draws it with the "Gradient" button cycling the 48 (needs KP3D_RESOURCES; without it the plain two colour gradient stays). The shell lays it behind the existing paint (destination over) because the way the engine combines the result with the picture was not read (`FUN_00131a78` copies a GL render into the page).
The pattern fill (`RPatternFill`) tiles a `tBMP` (id at `this + 0xee`, loaded by `FUN_0014e90e`, tile origin aligned to the rectangle's corner; `FUN_0013625c` copies the tile with mode 8 at every step of the tile's size); the patterns found by looking at the bitmaps are the 48 x 48 `tBMP`s 21400 to 21448 (colour textures: lava, ivy, cracked earth, snowflakes, hearts...) and 21500 to 21541 (grey ones, 21500 white) of Tp.MHK; the ids are a guess from the contents (the 21300 to 21347 run is the gradient swatches). The shell's Pattern tiles the picked one over the dragged box, lined up with the first point, copied over the paint; the "Pattern" button cycles the 91 (needs KP3D_RESOURCES; without it the stripes stay). How the original colours or combines the grey tiles (mode 8) was not read.

## Strip colour
`RStripColor` (vtable 0x347148) is an effect brush on the same rectangle driver as the other pixel effects (`FUN_0001a944` loops the rectangle, `FUN_0001ab6e` per pixel, `FUN_0001aaae` the effect: saturation to 0, or one step down in the alternate mode, the Option key tested at stroke start by `FUN_0001b5bc`). The effect was already in `KPColorEffects` (`KPEffectStripColor`); the shell now has it as the "Strip" tool.

## Tool manager mouse handlers
`RToolMgr` slots 4, 5, 7, 9 (`FUN_0013e356`, `FUN_0013e98a`, `FUN_0013e512`, `FUN_0013e7d4`) are the page's mouse and key entry points, reconstructed in `src/Engine/RToolMgr` (with the tool's calls named by vtable offset: +0x20 slot 8 begin, +0x28 slot 10 end, +0x30 slot 12 moved, +0x58 slot 22 start sound, +0x5c slot 23 stop sounds, +0x60 slot 24 update sounds, +0x2c slot 11 cancel, +0x84 slot 33 wants a stroke, +0x68 slot 26 prepare, +0x88 slot 34 after end) and tested in `tests/rtoolmgr_test.c`. A press outside the drawing area (+0x50...+0x56) is only refreshed; inside it a fresh stroke asks the tool whether it wants one, then begins with the settings and the press's modifier bit (+0x34), starts the sound and takes the mouse capture; a drag updates the sounds and moves the tool; a release asks the tool to end, and when it has the stroke is committed (the page's undo record closes), sounds stop, the capture is released and the application is notified (codes 0x37 and 0x15ce); Escape cancels. Slot 8 reports whether a stroke is in progress and slot 6 stores the page rectangle.

## The engine path end to end
`src/Engine/RRealBrushTool` is the first concrete tool on the reconstructed engine: the real brush as a subclass of `RToolBase` (slot 9 walks from the last point to the new one with `RToolBaseStrokeLine`, slot 19 lays a pad at the position the segments reached with `KPRealBrushStamp`, slot 35 lays the first pad at the press: which slot the original uses for that is not known). `RToolMgr`'s mouse handlers drive it through the `RTool` adapter it carries, and `tests/engine_brush_test.c` (arm64 and x86_64) draws a stroke with press, drags and release into a picture. The shell's tools do not use this path yet; moving the canvas onto it means a page object that owns the picture and feeds the manager mouse events, which is the next piece.

`src/Engine/KPEnginePage` is the page for that path: it owns the picture, the manager and the current tool and turns host mouse events into the manager's messages (press, drag, release; the pad is restored at each press). `tests/enginepage_test.c` covers it on both architectures, and `tests/engine_parity.m` (with `KP3D_RESOURCES`) draws the same horizontal stroke with the shell canvas and with the engine page for the Marker, Crayon, Chalk and Bristle sections of the original: the painted area is identical for the three sections without spatter and the alpha stays close (the differences are the stamp offsets of overlapping soft pads); Chalk has spatter, where the engine page's random source gives 0 (always paint) and the shell's is `drand48`.

With `KP3D_ENGINE=1` the shell canvas draws its plain real brushes (Marker, Crayon, Chalk, Bristle, Drippy and the custom brushes) through `KPEnginePage`, so the tool manager and the base tool run in the app: a press, the drags and the release of the mouse reach `RToolMgr` and the `RRealBrushTool` stamps the pads. Without the variable the shell's own stamping loop runs as before. The state the original's brush keeps itself (the texture map, the oscillation, the voice level that sizes the pad) reaches `RRealBrushTool` through its per-stamp hook (`beforeStamp`, which may swap the pad and set an offset and a texture). One difference: the engine path stamps once for a click (the shell twice, as its step loop includes both ends). The touchless brushes still stamp through the shell. `canvas_test` passes in both modes, and the click test with `KP3D_ENGINE=1` shows 0 problems.

`src/Engine/RPadBrushTool` puts the blur and smear brushes on the same base: slot 9 walks the stroke (spacing 1 for blur, 2 for smear), slot 19 stamps the blur pad (`KPBlurBrushStamp`) or runs one smear step (`KPSmearBrushStep`), the press starts the smear's carried square. `KPEnginePage` hosts it (`KPEnginePageSetPadBrush`), `tests/engine_padbrush_test.c` runs both on arm64 and x86_64, and with `KP3D_ENGINE=1` the canvas's Blur and Smear (when the pads are available) go through the manager too.

Extrusion joins blur and smear in `RPadBrushTool` (kind `RPadBrushExtrusion`, with the glint pad and colour set by `RPadBrushToolSetExtrusion`), and `src/Engine/RPixelFxTool` is the per-pixel effect brush on the base tool (the effect over the round pen area at each segment, once per pixel per stroke), hosted by `KPEnginePageSetPixelFx`; `tests/engine_pixelfx_test.c` and the extended `tests/engine_padbrush_test.c` pass on arm64 and x86_64. With `KP3D_ENGINE=1` the canvas's extrusion and its simple per-pixel effects (everything `strokeEffect:` runs; the emboss and edge neighbour effects, the warp tools and the shell-only tools still use the shell code) go through the tool manager as well, and changing the tool ends an open engine stroke.

`RPixelFxTool` also runs the emboss and edge brushes (`RPixelFxToolSetNeighbor`: the neighbour two right and two below is read from a copy of the picture taken at the press), and `src/Engine/RWarpTool` is the whole-picture effect tools (the warp driver, flip and shear) on the base tool: a press applies the effect around the point. `tests/engine_warp_test.c` and the extended `tests/engine_pixelfx_test.c` pass on arm64 and x86_64, and with `KP3D_ENGINE=1` the canvas's emboss, edge and all warp tools go through the tool manager. What still runs on the shell's own code under the switch: the timer-driven tools (spiral, particles, touchless), the shape and fill tools, text, stamps, the transitions and the cut tools.

`src/Engine/RDragTool` carries the rectangle-drag tools (lines, squares, circles and outlines, gradient, pattern, rainbow, doors, windows, roofs, curves, the cut boxes) on the base tool: the press records the start, drags the current point, the release calls `commit`, where the canvas paints the box with its own code (the engine's code for those tools sits on a page and region layer that is not reconstructed, so the paint stays the shell's; the sequence of messages through the tool manager is the engine's). `tests/engine_drag_test.c` runs on both architectures, and `canvas_test` now drives a Square with real press and release events in each mode. `KP3D_ENGINE_TRACE=1` prints a line for every engine stroke end and drag-box commit, to see that the path is taken.

`RToolMgr_Idle` delivers the page's timer ticks to the current tool while a stroke is in progress (the `idle` member of `RTool`; which engine message carries the original's ticks was not traced, so the tick is the shell's), and `src/Engine/RTimerTool` is the timer tool on the base tool: `start` at the press, `tick` per idle, `stop` at the release or Escape. With `KP3D_ENGINE=1` the shell's Spiral runs on it (the canvas's NSTimer calls `KPEnginePageIdle`; the spiral's own step paints). `tests/engine_timer_test.c` passes on arm64 and x86_64 and `canvas_test` drives the Spiral with real press, timer and release events in every mode. The particle emitter, the touchless brushes and the multi-click tools (polygon, curve, free cut) are not on it yet.
