# Porting the original engine

Scope measured from the i386 slice (`nm -u`): 2,057 undefined symbols, about 1,800 of them outside the C++ runtime, imported from Carbon (QuickDraw, Controls, Events, Files, Resource and Window Managers), QuickTime and QTKit, AGL/OpenGL, CoreAudio and AudioToolbox, plus the app's own frameworks (SMKCarbonKit, SMKAudioFoundation, SMKFoundation, SMKCoreAdditions, SMKiMovieExport, SMKiAppsImport, GData, SMKCheckForUpdates).

Order of work:
1. Recompile route, not binary translation: the code is decompiled to `analysis/decomp` (about 13,900 functions), but it is not source. The practical route is a shim library that supplies the imported Carbon and QuickTime symbols on top of Core Graphics, AppKit and AVFoundation, and then a recompilation of the engine from reconstructed sources, class by class from the RTTI map (`tools/kp3d/vtables.py`).
2. Shim QuickDraw first (GrafPort, BitMap, PixMap, Region, CopyBits, Pen and Text calls), since the page and brush classes draw through it.
3. Then the Event and Control Managers (SMKCarbonKit is already ported), Resource/File Manager over the Mohawk readers in `src/MHK`, and QuickTime over AVFoundation.
4. Replace the AGL/OpenGL gradient and 3D paths with Core Graphics or Metal.
5. Bring up the tool manager (message codes `tclk`, `tulk`, `tfst`, `chng`, `born`, `acct`, `dact`, `kild`) and the page class, after which each tool class can run as it is, replacing the shell's own tools.

Nothing in steps 1 to 5 exists yet beyond the pieces listed in `docs/inventory.md`.

Step 2 of the engine port has begun: `src/QuickDraw/QDRect` carries the Rect and Point calls (prefixed QD; vertical-first Point as in QuickDraw), tested in `tests/qdrect_test.c`. GrafPort, PixMap, Region and CopyBits are next.

`src/QuickDraw/QDRegion` adds regions as disjoint rectangle sets (new, dispose, rect, copy, offset, union, intersection, difference, xor, point and rect tests, bounds, area), tested in `tests/qdregion_test.c`. Still to do in the shim: GrafPort, PixMap, CopyBits, pen and text calls.

`src/QuickDraw/QDPixMap` adds 32-bit pixel maps and CopyBits (srcCopy, Or, Xor, Bic and their Not variants, nearest-neighbour stretch, mask region, clipping, overlapping blits), tested in `tests/qdpixmap_test.c`. GrafPort (pen, fore and back colours, clip region, text) is next.

`src/QuickDraw/QDGrafPort` adds the port (pixel map, fore and back colours, clip region, pen position, size and mode) with MoveTo, LineTo, Paint, Erase, Invert and Frame for rects and Paint, Erase and Frame for ovals, tested in `tests/qdgrafport_test.c`. Still to do: text, polygons and round rects, PicHandles, GWorlds, the Control, Event and Window Manager layers.

`src/QuickDraw/QDGWorld` adds offscreen worlds (new, dispose, pixmap, update bounds) and even-odd polygons, polygon frames and round rects, tested in `tests/qdgworld_test.c`. Still to do: text, PicHandles, the Control, Event and Window Manager layers.

`src/QuickDraw/QDText` adds TextFont, TextSize, StringWidth, FontAscent/Descent and DrawString over Core Text (MacRoman strings, pen at the baseline, clip and pen mode honoured, no antialiasing as in QuickDraw), tested in `tests/qdtext_test.c`. Still to do: PicHandles, the Control, Event and Window Manager layers.

`src/QuickDraw/QDEvent` adds the Event Manager queue (post, get, avail, flush with stop mask, 64 entries), tested in `tests/qdevent_test.c`. Still to do: PicHandles, the Control and Window Manager layers, and feeding the queue from the shell.

`src/QuickDraw/QDWindow` adds the Window Manager core (z-ordered list, show, hide, select, send behind, move, FindWindow hit parts with title bar and go-away box, per-window update regions that grow when a window above moves away), tested in `tests/qdwindow_test.c`. Still to do: PicHandles, the Control Manager, and feeding the event queue and windows from the shell.

`src/QuickDraw/QDControl` adds the Control Manager core (push button, check box, radio button, scroll bar; value and range with clamping, show, hide, dim, FindControl and TestControl part codes, simulated clicks with exclusive radio buttons and scroll steps), tested in `tests/qdcontrol_test.c`. Still to do: PicHandles, and feeding the event queue, windows and controls from the shell.

`src/QuickDraw/QDPicture` adds pictures (open, record colour, pen size, lines, rect and oval paint, rect frame, polygon paint; close; replay scaled into a destination rect with the caller's port state restored), tested in `tests/qdpicture_test.c`. Pictures also record text and CopyBits (a copy of the pixels is kept). `tools/test_quickdraw.sh` runs every shim test on both architectures. Still to do: feeding the event queue, windows and controls from the shell.

## Engine reconstruction
`src/Engine/RToolMgr` is the first reconstructed engine class: the tool manager message handler (`FUN_0013e5d8`), with the original i386 offsets noted in the header and a dispatch test in `tests/rtoolmgr_test.c`. The page and tool classes it talks to (vtable calls at +0x10, +0x14, +0x38, +0x70, +0x74) are represented by function pointers until they are reconstructed too.

`src/QuickDraw/QDTextEdit` is the TextEdit shim the text page object needs (see the `RTextPageObject` note in `docs/inventory.md`): a record of MacRoman text in a destination rectangle with word wrap at spaces (and inside a word wider than the box), insert, delete, Backspace and forward delete, the arrow keys, click and shift-click selection, offset to point and point to offset, left, center and right justification, and `QDTEUpdate` drawing the lines with the selection inverted; tested in `tests/qdtextedit_test.c` on both architectures. Style runs are in (`QDTESetRunStyle`: a font and size per range, the shape of the `tSTL` data: line height from the tallest run, new text takes the style of the character before it, deleted ranges drop their runs); what the original's `tSTL` bytes hold (bold, italic and colour as well) was not read, and the editing frame is not done. The shell's Text tool edits a record (see `docs/inventory.md`), with a single style.

The Event Manager shim is now fed from the shell: `KPCanvasView` posts every press, release and key (and key repeat as an auto key) into `QDEvent` with the point in the canvas's pixels (row 0 on top, QuickDraw's local coordinates), the Mac modifier bits (command 0x100, shift 0x200, caps lock 0x400, option 0x800, control 0x1000), ticks of 1/60 second and, for keys, the MacRoman character with the key code above it; `canvas_test` checks the three event kinds. Nothing consumes the queue yet (it keeps the last 64): the consumers are the panels' controls and windows, which still need the engine's panel classes reconstructed on top of `QDWindow` and `QDControl`.

`src/QuickDraw/QDEventHandler` is the Carbon event handler registry the library panels' init needs (`FUN_000d876e` calls `GetApplicationEventTarget` and `InstallEventHandler` with the types 'appl' 1, and 'appa'/'aiac'... as listed in `docs/inventory.md`): install and remove handlers on a target (the application target is a fixed one), build events with a class, a kind and up to eight integer parameters, and `QDSendEventToEventTarget` offers an event to the matching handlers newest first until one returns 0 (`eventNotHandledErr` -9874 otherwise); tested in `tests/qdeventhandler_test.c`. The application singleton's own message set (the two messages 0x128 and 0x122 the init sends it) is still unmapped, and nothing in the shell sends application events yet.

`src/Engine/RLibraryList` holds the item list and selection logic of the library panels as read from `RToonsPanel` slots 43, 45 and 24 (see `docs/inventory.md`): items with a name and category (regular toons before 3D toons), numbering per category, the two tabs with a selection each, and the up and down keys that step over "-" separators; tested in `tests/librarylist_test.c`. The drawing, the control plumbing and the preferences are not part of it, and the shell's toon list window ("Toon list" button) uses it for its tabs and remembered selections.

`src/Engine/RLibraryPanel` is the first consumer of the event queue, built on `QDWindow` and `QDControl`: a window with two tab radio buttons, a scroll bar and rows of `RLibraryList` items for the current tab, driven by `QDEvent` records (presses on tabs, scroll bar parts and rows with a double press within 20 ticks, the up and down keys over separators and Return); tested in `tests/librarypanel_test.c` with hand-made event records. It has no drawing (the panels' art and the rows' text are not drawn) and the shell's list windows still use AppKit tables; `KPCanvasView` posts its events but the panel's window is not one the canvas knows, so wiring a panel window into the shell's event posting is the next step.
