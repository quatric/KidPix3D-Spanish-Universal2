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
