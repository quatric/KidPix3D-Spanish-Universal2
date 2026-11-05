# Kid Pix 3D Spanish Edition

This port is of the Spanish Edition trial, `KP3DESMacTrial.dmg` on the MacKiev mirror. It is a separate version from the English
port (`KidPix3D-Universal2`), with its own build, bundle and data. The code started from that port because the two editions share
the engine, as shown below. Where the English port's reconstruction holds for 2.2.2, it is used as is.

| | English | Spanish Edition |
|---|---|---|
| Version | 2.2.4 (build 1137) | 2.2.2 (build 856) |
| Bundle id | `com.mackiev.kidpix3d` | `com.mackiev.kidpix3d.es` |
| Executable | `Kid Pix 3D` (i386 + ppc) | `Kid Pix` (i386 + ppc), plus the trial's `serializer` |
| Frameworks | ... `SMKCheckForUpdates` | ... `SMKSubmitInfo` in its place |

## Getting the original

The disk image holds the Mill installer `Instalador Kid Pix.app`, the libraries (`Setup/Bibliotecas`, 2.9 GB) and the Acapela voices.

    hdiutil attach -readonly -nobrowse -mountpoint mnt KP3DESMacTrial.dmg
    clang -framework Foundation -lz tools/millpack/zplist_json.m -o build/zplist_json
    build/zplist_json "mnt/Instalador Kid Pix.app/Contents/Resources/Archive.zplist" > zplist.json
    python3 -I tools/millpack/zp_tree.py "mnt/Instalador Kid Pix.app/Contents/Resources/Archive.zp" zplist.json orig
    ditto mnt/Setup/Bibliotecas "orig/Kid Pix 3D Spanish Edition.app/Contents/Resources/Bibliotecas"

The last step is the installer's "Copy Libraries" task (`$LAUNCH_PATH/../Bibliotecas` to `Contents/Resources/Bibliotecas`).
`zp_tree.py` rebuilds all 511 entries of the app with their symlinks and permissions; every size matches the list.

## Layout

The English edition keeps its localized data in `Resources/en.lproj`. The Spanish Edition is single-language, so everything is at
the top of `Resources`:

| What | English | Spanish Edition |
|---|---|---|
| cfg | `en.lproj/KPD3.cfg` | `KPD3.cfg` |
| localized archives | `en.lproj/Data/*.MHK` | `Data/*.MHK` |
| shared archives | `Data/*.MHK` | `Data/*.MHK` |
| libraries | `Contents/Libraries/<kind>` + `en.lproj/Libraries/<kind>` | `Bibliotecas/<Fondos, Sonidos, Estampillas, Calcomanías, Caricaturas, Películas, Marcos>` |
| Idea Machine | `en.lproj/Idea Machine` | `Máquina de Ideas` |
| strings, plists, nibs | `en.lproj` | `Spanish.lproj` |
| user guide | `en.lproj/Kid Pix User Guide.pdf` | `Spanish.lproj/Guía de Usuario Kid Pix.pdf` |

The original does not hard-code any of these. It builds them from `[LoginlessDirectoryOrganization]` in KPD3.cfg: for example
`DataPath = "$(ApplicationResourcesPath)/Data"`, where `$(NAME)` is another key or a `SYS_*` name filled in at start-up
(`FUN_0017a5f6`). The Spanish cfg sets `ApplicationResourcesPath` to the bundle's Resources folder and names the folders in Spanish.
It has no `NonLocalized` keys. `src/App/KPPaths.{h,m}` reproduces this, and every place that opened `en.lproj/...` or `Data/...`
now goes through `KPResourcePath`. The `.klb` file names are the same in both editions (`Fantasy.klb`, `3D Animals.klb`); only
the folders differ.

## The data against 2.2.4

`tools/variant/mhkdir.c` lists an archive's resources (type, id, length, hash) with the port's own MHK reader. Every differing
archive was compared resource by resource:

- Every MHK the port reads has the same resource ids in both editions (`MBTN`, `MRGN`, `tSCR`, `tBMP`, `tBMH`, `REGS`, `tCNT`). The
  differences are the translated pictures (`tBMP`/`tBMH`) and recordings (`tWAV`).
  - `EaselHelp.MHK` has 48 extra help recordings (20251 and up).
  - `Tools/Cyclic.MHK` has one extra brush (25500).
  - `Tools/Tp.MHK` has one extra sound (22093).
  - `Tools/WackyBrushSounds.MHK` has one extra sound (7434).
- `Buttons.MHK` lacks `tSCR` 7032 to 7036. The port does not read them.
- Missing from 2.2.2: `Tools/Tp_Stickers.MHK` and `Buttons(Original).MHK`. The port reads neither.
- KPD3.cfg: the tool sections differ only in a few sound ids (for example `stopSoundID` / `loopSoundID`). The port reads them from
  the cfg, so it picks up the 2.2.2 values.
- `FramesCategories.plist` names its categories in Spanish (`Aventura`, `Diario`, `Fantasía`). The port takes the names from the
  plist, in name order, which is the same order as Adventure, Everyday, Fantasy.

## The code against 2.2.4

`tools/variant/sigmap.py` finds each of 2.2.4's 13,909 decompiled functions in the 2.2.2 executable by masked byte signature. The
mask covers call and jump targets, addresses and PIC displacements. The result is `docs/es-2.2.2-function-map.tsv` (2.2.4 address,
2.2.2 address, size, how it matched):

- 6,772 match uniquely. 1,808 match at the neighbouring functions' offset. 62 more match on a second pass that tries the deltas of
  matched neighbours.
- 3,708 have several identical copies (small thunks and accessors); the one nearest the running offset is taken.
- 1,559 have no match. These are the functions 2.2.4 changed or added: start there when 2.2.2 behaves differently.
- 2.2.2 was linked with the object files in another order. The map shows about a dozen long blocks, each moved by a constant offset
  (for example 2.2.4 `0x1e2ce8`–`0x214132` is at +`0x5c8fc` in 2.2.2).

The Objective-C classes match too. 2.2.2 lacks eight classes that 2.2.4 added (`RAccessoryViewController` and the import/export
accessory views, `RChooseFileDialogController`, `RPreferencesUpdatePage`, `RSaveAsTemplateAccesseryViewController`). The port
keeps them; they cost nothing here.

Regenerate the map with the English port's decompilation:

    EN=../KidPix3D-Universal2/analysis
    lipo "orig/Kid Pix 3D Spanish Edition.app/Contents/MacOS/Kid Pix" -thin i386 -output KidPix-es-i386
    python3 -I tools/variant/sigmap.py $EN/decomp/KidPix3D-i386/index.tsv $EN/KidPix3D-i386 KidPix-es-i386 docs/es-2.2.2-function-map.tsv

## Known

- The stamp panel has a tab for each stamp set, but only up to `RLIB_MAX_TABS` (16). The Spanish Edition has 20 sets, so the click
  test's check `tabCount == sets` fails. The English port fails the same check with 21 sets (with the Hebrew pack), so this is not
  specific to this edition.
- The shell's own menus and window titles are still the English port's. The original's Spanish strings are in
  `Spanish.lproj/Localizable.strings`, not yet used.
- The trial's `serializer`, the registration and trial windows (`TrialInformationWindow.nib`, `LocalizableTrial.strings`) and
  `SMKSubmitInfo` are not ported.
