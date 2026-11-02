# Port status

Ported: all 80 tools of the shell (every tool the 2.2.4 factory constructs, plus ColorCycle), the shell's paint,
object, document, export and slide show code, built as x86_64 + arm64 with `tools/test_all.sh` passing on both.

`WaterCleaner` needs no port: the tool-object builder (`FUN_000f2048`) and the factory (`FUN_000f9d5a`) never construct it
(`docs/engine-port-plan.md`, "WaterCleaner settled"). It is a name and a sound section only, like Confetti and Dots.

## Settled from the binary
Slide Show registry layout: `KPSlideShowRegistryParser`, `KPSlideParserDelegate` and `KPSlideOptionsParserDelegate` take every value from the
text of child elements (`parser:didEndElement:value:topElement:`; the start handlers never read the attributes argument), so the
shell's child-element layout is the original's. The slide parser keeps only `pageIndex`, `pageName` and `documentName`.

`tSTL` styled text: the 48 byte record is decoded (`docs/engine-port-plan.md`, "tSTL record fields"). The colour words are copied raw
(`FUN_0018330e`), so on the original's i386 they are little-endian, which is what `QDTextEdit.c` reads and writes.

Anaglyph: the original's `AnaglyphGenerator` produces a difference mask and contains no red/cyan mix (`docs/engine-port-plan.md`,
"Anaglyph generator (decoded)"). The shell's red/cyan export is its own addition, labelled as such, not a port gap.

## Blocked by missing evidence (not by missing work)
The original cannot run on this macOS and no sample files exist, so these stay as the best reading of the binary:
- Slide Show registry: the `advanceType` value strings and sound references. The binary holds only the element names (`advanceType` is a
  name constant in `FUN_00007664`; the only related strings are the `ManualAdvance` menu items), so no value can be read from it.
- The microphone level scale (a runtime value of the audio capture, not in the code).

## Not ported on purpose
iMovie HD, DV and Slide Show To Go exports target applications and formats that no longer exist on current macOS.

## Checked, not open
- The "wire a saved document's blob into the text tool" and "real open and save panels" notes in `docs/engine-port-plan.md` are superseded:
  `editingStyleBlob` / `applyEditingStyleBlob:` and the `QDNav` open and save panels are in the shell (see "tSTL blobs in the shell's text tool").
- The original install (`kidpix3d-work/orig`) was searched in full: it holds no saved document, no `tSTL` resource, no slide show file and no
  `advanceType` value string (the name appears once, in the executable). The two evidence-blocked items above therefore cannot be settled from it.
- iTunes export: ported as File > Export Movie to Music (the movie is written to a temporary file and added to the Music library by AppleScript; untested, as the add needs the Music app and a library).

## Function count (`tools/porting_count.py`)
Of the 13,907 functions Ghidra found in the i386 slice of `Kid Pix 3D`, 179 are cited by address in `src/` and `tests/` and 407 in `src/`,
`tests/` or `docs/` (2.9%). The count understates the port: the port is a reconstruction of behaviour, not a function-for-function translation.
- 6,361 functions are under 64 bytes (thunks, accessors, `std::` template instances), 96 of them cited.
- 734 are Objective-C methods (the Cocoa shell, the slide show and registry code), cited by selector name, not by address, so counted 0 here.
- 7,062 others are 64 bytes or more, 311 cited. Many of these are `std::` and Carbon / QuickTime glue the shell replaces with the platform's own.
Small self-contained candidates still uncited (344 between 120 and 400 bytes, no calls) were sampled: the first ones are `std::find`
instances and a CFString-to-C-string helper, which a port does not translate.

## Video recording (RVideoRecordingWindowController, RCountDownViewController, QTECaptureDeviceList)

Ported onto HSQTKit (copied from HyperStudioAuthor-Universal2 into `src/HSQTKit`, QTKit over AVFoundation) as `src/App/KPVideoRecording.{h,m}`:
`KPCaptureDeviceList` (device list kept in step with plug/unplug, mirrored into the popups), `KPCountDown` (3-2-1, one tick a second; the tick after "1" ends it),
`KPVideoRecordingController` (record/stop with the original's flag word, temp `.mov`, preview, playback, Import, costume-frame guideline). File > Record Video…
Import copies the take to Movies/Kid Pix 3D (the original placed a `MooV` object in the page; the shell has no movie objects). Count-down, time labels, device menu and
window controls are tested (`tests/kpvideorecording_test.m`); the camera path itself is unverified (no camera here). The bundle now declares NSCameraUsageDescription.

Console buttons wired from the user guide's Paint Zone picture and the position of each button's art (`KPEaselView` hit map): 281 Save, 285 Create New Picture, 242 Print, 266 firehose screen eraser, 270 Go to Slide Show, 301 Flipbook (adds a slide), 239 Help (opens the User Guide PDF), 222 to 225 and 267 as before. The play/stop pair (243, 244), 238, 300 and the projector buttons (302, 303) are not wired (later wired; see the button names below). The tool trays of Tp.MHK (MBTN 9383 for Text, 926 for the cut tools) show with their art; their buttons do not act yet.
The original's colour cursors (Data/General.MHK tCUR, `src/App/KPCursors`): 4124 byte 32 x 32 ARGB ones and the four 8232 byte two picture ones (chalk, crayon, marker, pencil) are read with their hot spots; the canvas shows one per tool (pencil, chalk, crayon, marker, eraser, stamp, bucket, spray can, text, scissors, mixer for the effect tools, crosshair for shapes, paintbrush for the brushes). The cyan parts of a tool's cursor take the drawing colour, as the console's brushes do. The pointing glove (10030) shows over the console's and the tray's buttons, outside the page. The 1 bit cursors (466 to 546 bytes), the other hands (10008, 10009, 10014, 10031), help and pin cursors are not used yet (the dropper's is, 10006).
The start-up card (`src/App/KPSplash`, Splash.MHK tSCR 1001, 72 frames, tWAV 1000) shows over the window when the resources are there and closes at its end or on a click or key; tempo 90 is played at 30 frames a second, which is a guess. KP3D_NOSPLASH=1 skips it.
The slide show console (Picker.MHK: tBMP 5000, MBTN 888, sounds numbered from 5000) opens from the paint console's Go to Slide Show button (270) in its own window via `KPEaselView slideShowViewWithResourcesPath:`; only Extended Help (1374) and the top right round window (1370, plays the show) are wired, by the user guide's picture; the other 26 buttons show art and play sounds only.

The colour picker (Edit > Colors) shows the hexagon mask of BigPicker.MHK (tBMP 1500) filled with a generated colour wheel; the original swatch colours are not read from the archive, and the picker is not yet tied to the console colour wheel.

Dialogs: `KPEaselView dialogViewWithResourcesPath:name:` loads any of the original dialog archives (EnterName, EnterSnd, SlideShow, TimerSettings, TransSound, RDlgLogin, RFlattenDlg, RPickBgColorDlg, RPronounceDlg, RABCTextDlg, StampEd, PickerUndo) as a view of the lowest tSCR with the first MBTN as buttons. The picture is every script no button uses, drawn at its rectangle, so the panel shows whole. They line up since `REGS` hot spot tables with one leading word (13 cels, 14 words) are read with that word skipped. SlideShow and TimerSettings still draw a few state variants stacked and run past the bottom, and none of them is opened by the app yet.

Edit > Alphabet Text… opens the original RABCTextDlg (OK 1395, Cancel 1396) with an entry field over its white box; OK sets the Letters brush's text.

The colour wheel at the console's bottom left has no MBTN record; a press on that part of the picture (`pictureHandler`) opens the colour picker. With the hot spot fix the eight tool wells show their icons.

File > Slide Show Timer… opens the original TimerSettings dialog (arrows 1410/1412 step the seconds, OK 1395 saves the interval, 1462 applies it to every slide); the other ways to advance (mouse click, key, text, sound) are shown but not supported. Untested in the app: only that the dialog loads.
- File > Slide Show Transitions… opens the original TransSound dialog art with pop-up menus over its Transition and Sound fields (picture grids and Preview not ported).
- The console Save button first asks the page name (EnterName art with a text field), which becomes the save panel's default name.
- File > Flatten… (RFlattenDlg art): both choice buttons bake the placed 3D objects into the painting; File > Slide Show Background Color… (RPickBgColorDlg, swatch colours sampled from its art) sets the player's letterbox colour; console 243/244 play/stop (by their art; now Play picture, see below).
- File > Stamp Editor… (StampEd art): 128 px bitmap at 2x with pencil, brush, eraser, turn, flip, undo, restore, 6x13 swatches read from the art; OK sets the Stamp tool's picture. Tool identities by art only.
- Console buttons checked against the original's own names (ExtendedHelp.plist gives each row of MBTN 75 a help id, Localizable.strings its HintStrings and HelpStrings): 238 is the Paper Texture Canister ("Click to change the paper texture. Use Chalk, Crayon or Marker to see the paper texture when you draw."), not a size slider; 243 and 244 are Play picture and its stop (the page's animations, sounds and movies), not the slide show; 300 is Export to 3D, not the glasses. 238 unrolls the canister's film strip (script 1055, the original's `FUN_0005949c` / `FUN_0009013c`: the page opened is the texture over 7) with seven swatches a page (tBMP 17021 to 17041, palette 17000, cells 1057 to 1070 with the chosen one in red, arrows 1071 and 1074); a pick sets the texture map Chalk, Crayon and Marker draw through (TextureMaps.MHK 12300 + n, 0 none). 243 plays the page's sounds mixed, the stop square up until they end; 300 exports the anaglyph picture. Create New Picture (285) and Quit ask about saving a changed page in the original's words (RDlgWarnings.AboutToCreateNew, FileStrings.SaveChangesPrompt) in its blue alert.
- File > Say It This Way… (RPronounceDlg: speaks both boxes with the system voice, Enter keeps the pair in the Pronunciations default; not yet used by the read-aloud) and File > Login… (RDlgLogin: a user list in the KidPixUsers default, Go sets KidPixCurrentUser).
- File > Slide Show Options… (SlideShow art, both stacked cards drawn): Play Sound and Play Text ticks keep the Slide Show Sounds and Read Aloud preferences.
- Text tray font button (210) cycles Helvetica, Times and Courier (canvas changeTextFamily:), keeping bold, italic and size; its job is a guess from the art. Underline (209, a toggle) and left, centre, right (204 to 206) also act on the text box, by their art.
- Cut tool tray (MBTN 926): Bring to Front, Bring Forward, Send Backward, Send to Back (named in the art; message numbers by position) reorder the chosen placed 3D object (the last placed or Command-pressed), an undo step; Make Sticker (22361, by position) turns the lifted cut into the Stamp tool's picture (beeps when nothing is lifted; only the empty case is tested).
- Backgrounds tray (MBTN 9384, shown by console 224): tabs BACK (starry sky), PROJ (next Idea Machine page), MAPS (beeps, no map art), by the three categories of Backgrounds.plist; untested in the app. Trays 9385 and 678 are not wired (678's frame 0 art is blank).
- Edit > Eye Dropper (Command-I): the user guide's Color Picker dropper; the next press in the picture takes the colour under it (white over nothing), `KPCanvasView.eyeDropper`; while armed the cursor is the original's dropper (tCUR 10006, found by its picture), and the tool's cursor returns after the pick.
- Dragging a placed 3D object (Command-press) shows the original's grab hand (tCUR 10009, by its picture) and the tool's cursor returns on release (`KPCanvasView.grabCursor`). The hand (10008), help (10023) and microphone (10021) cursors are in the cursor table but nothing uses them yet. Trays 9385 and 678: no code or plist in the install names them (searched the decompiled functions for the ids), so they stay unwired.

- Slide show console (Picker.MHK), all 16 buttons now act: Save 1373, Print 1372 (one slide a page), 300 export, 1530 / 1371 transition options, 1531 (OFF: No Transition), 1521 / 1522 soundtrack import and removal, 1463 slide list, 1363 trash, 1365 new show, 1370 play, 1374 help, 5567 back to the Paint Zone, and the blue pair 302 / 303 as undo and redo of the slide list (`KPSlideShow` `undo` / `redo`, 20 deep, one step for a set-all-times edit; tested in `tests/slideshow_test.m`). Their jobs come from the user guide's picture and the art, not from the binary.
- `RBubbleCleaner` (the one class name in the binary with no counterpart here) has no vtable of its own: its typeinfo is referenced only by exception type tables, nothing constructs it. Nothing to port.
- File > Slide Show Click to Advance: the player stops running the slides' times (`KPSlideShowView.manualAdvance`); a click, Space or an arrow changes slide and a click on the last slide ends the show. This is the "mouse click" way to advance the Timer dialog lists; key, text and sound advance are still not supported.

## What is left (879 functions, 93.7% cited)
`tools/gen_vm_ports.py` turns 3,480 functions into operation-table rows; the 879 it still skips (`VMREASONS=1` lists why) are 153 with
decompiler artifacts (`unaff_`, `extraout_`, `stack0x`, floating-point `double`), 134 with statements outside its grammar (Carbon, CoreFoundation,
AudioConverter, ATSU and QuickTime calls with computed arguments, switch-table labels), and a tail of odd operands. Sampled by size, the smallest
are stack-argument thunks (`_ATSUSetLineControls` over `&stack0x0000000c`), indirect-jump trampolines the decompiler could not resolve, and
`CONCAT44` register artifacts; the shell replaces the platform calls with AppKit, AVFoundation and CoreText. A try at renaming `*Stack_*`
arrays to `local_` names lost 25 ports and was dropped.

## Note on the function count
`tools/porting_count.py` counts only functions cited by address, so it understates what is reconstructed. Example: the six 409-byte functions `FUN_00017400`, `FUN_00017f8a`, `FUN_00018cf2`, `FUN_0001987a`, `FUN_0001a614` and `FUN_0001c0a0` are the per-effect row loops of the warp effects (each calls one mapping function and shares the same copy loop); the effects they serve are in `src/Effects/KPWarpEffects`, with the mapping functions cited in `docs/inventory.md` (for example `FUN_00017644`, `FUN_00018f36`). Of the uncited functions that remain, the call-free ones read in the latest passes were mostly `std` templates and field initialisers; the real remainder is object methods that need their classes reconstructed first.

Shipped look: the window shows only the original console (Easel.MHK) on a black stage and starts in native full screen, with the Splash.MHK card over the whole screen while it does. The button rows, tool strip, colour well and status label are the test harness: they stay hidden unless KP3D_DEBUGUI=1 (the self test, demo and click test modes turn them on by themselves). The 1024 x 768 console is centred at its own size, not scaled to the screen.

## Start-up movie (found, not played yet)
`Data/StartupMovie.MHK` (52 MB, KPD3.cfg `[StartupMovie]`) is the opening animation. It is not a movie file: tSCR 11000 is 267 frames of tool props (mixer, microphone, brush, glue, spray can) at 1024 x 768, tempo 100, and tSCR 11001 to 11012 are twelve more sprites over the same cel set (tBMH 11000), with tWAV 11000 (30.6 s at 22050 Hz). The page object (`FUN_00087134`, `FUN_00087bc8`) draws them over `StarySky` and chains them: each sprite is created with the completion callback `FUN_000878c0`, which runs the next of 11 steps (step 0 is the Splash card, sprite 1001; step 2 starts tWAV 11000). The order, start offsets and tempo to seconds are not settled, so the shell does not play it yet.

The splash card runs at tempo / 6 frames a second (a guess), with its sound starting at frame 26 where the script's sound op sits. `KP3D_UITEST=1` (with the shipped layout) sends a press and release at every console button and prints the ones that do not arrive.

## Start-up movie (played)
`KPSplash` plays `en.lproj/Data/StartupMovie.MHK` after the Splash card (skipped by `KP3D_NOSTARTUP`, the Skip Startup Movie preference 104, or a missing archive): the master script 11000 is the clock (267 frames) and the sprites are chained by their lengths as the original's page object does (11002, 11005, 11004 the logo, 11007 + 11011 with the still props 11006 / 11010 and 11003 / 11001, 11008 + 11009, 11012), which adds up to 264 frames. The sprites sit at their script rectangle's origin (`MHKPlayerOrigin`) and hold their last frame; tWAV 11000 starts with it. The rate is a guess: tempo 100 played at 10 frames a second (`KP3D_STARTUP_FPS` overrides), which ends the picture near the sound's 30.6 seconds. The sky behind it is a flat dark blue, not StarySky; the stage is shown at 1024 x 768 centred, not scaled up.

The stars of StarySky.MHK (tBMP 6000) are now the stage behind the console (`KPStageView`) and behind the start-up movie, which is scaled up to fill the screen; the page itself starts blank instead of holding the stars, as in the original's screenshots.

Start-up movie layering: the master 11000 is the props layer and is drawn last, in front of the monitor sprites, at its rectangle's origin (0, 20), which is where its tools line up with the still props of 11010 (checked by shifting the alpha masks against each other); before, it was drawn first at (0, 0), so the mixer sat 20 px high and the tools that light up were hidden behind the monitor.

## Console fixes after the first play test
- Buttons: the three frames of a button's script are its states; the middle one is the raised button at rest (the outer two have the inset bevel of a pressed one, compared against the original's screenshot), so it is the resting art and the first frame of the pressed script the pressed art. Scripts of four or more frames (the firehose, 1089 / 1090) are animations: pressing plays the extend script (hose out), releasing plays the retract one back to rest, ending coiled at the canister.
- The undo guy: Easel.MHK 1094 is his face over the pod's ball and 1095 to 1115 his moves, one picked at random (with its sound op, tWAV 1000 + argument) on each undo or redo press (`playUndoGuy`).
- The stop square (244) is hidden until a slide show plays, so the play triangle (243) shows; the colour well's splat is tBMP 7000 tinted with the current colour (`setSplatColor:`, followed by KVO on the canvas colour).
- Tool trays (Tp.MHK, `KPToolTrayTables`): Draw 18400 (four brushes and the line and shape grid), Paint 18000 + 18200 (round sizes), Mix 18600, Eraser 18500 + 18201 (square sizes), Fill 18300. The app starts on Draw. The brushes are drawn in the current colour (cyan art, like the splat) and the art's pure green is a colour key. Which brush each button picks is by the pictures only (Draw: pencil, chalk, crayon, marker, then the grid in columns: line over curve, box over filled box, oval over filled oval, polygon over filled polygon, with the tall squiggle a pencil line; the pencil is a solid round line half the brush size across, 3 pixels at the least; Chalk, Crayon and Marker draw through the paper texture the canister picks (none at the start), the pencil never; Paint: drip, bristle, spray can; sizes 8, 18, 32); the right-hand tables 18001 to 18003, 18202, 18203, 18700 to 18902 are not placed yet.
- The login box (RDlgLogin) comes up after the opening unless Loginless is on (it now defaults to off). Its table 778 reads Done, Add, Delete, Quit: Done (or Return in the name box) makes the chosen or typed name the current user, adding a new one to the list, and Quit leaves Kid Pix.
- The opening runs card, spoken countdown, start-up movie, login. The countdown is text to speech (`AVSpeechSynthesizer`, from a user's description of the original; there is no art or sound for it): "Sequence start.", 10 down to 0 a second apiece, "Ignition.", with the MacKiev card still up. A click or key moves on to the next step (card or countdown to the movie, movie to the login, which stops the movie's soundtrack); `KP3D_NOSPEECH` and `KP3D_NOSOUND` skip the countdown, `KP3D_NOSTARTUP` and the Skip Startup Movie preference skip it and the movie.

- Brush icons of Tp.MHK: every frame of their scripts has two cels, the finished red picture (cels 199 and up in Tp.MHK's set 18000: lid, wooden cone, ferrule, shadow, real alpha) and, over it, a cyan copy of the part that takes the colour on a green key (cels 59 and up). The cyan one is a mask, not art: drawing both and keying the green hid everything outside the mask. The tray now draws the picture layer alone (`MHKPlayerDrawFrameBase`) and recolours its red parts with the current colour (`RecolouredImage`: shading from the red channel, highlights from the others; whites, greys, yellows and pinks stay). The Draw tray sits on backdrop 18044 (a pod behind each brush). The default colour is green. Building a button no longer decodes its set once a frame (one player a script), which had made switching trays take seconds.
- The login is a screen of the stage (`KPStageView showOverlay:`: the console hidden, the dialog art centred over the stars at the console's scale), not a window; only the debug layout still opens a panel. `KP3D_LOGINSHOT=file.png` saves it as a PNG. Its Done, Add, Delete and Quit pills draw whole; the blue focus frames of the list and the name box (scripts 7602, 7603) are left out, as the real fields draw their own.
