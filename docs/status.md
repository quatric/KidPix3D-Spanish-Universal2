# Port status

Ported: all 80 tools of the shell (every tool the 2.2.4 factory constructs, plus ColorCycle), the shell's paint,
object, document, export and slide show code, built as x86_64 + arm64 with `tools/test_all.sh` passing on both.

`WaterCleaner` needs no port: the tool-object builder (`FUN_000f2048`) and the factory (`FUN_000f9d5a`) never construct it
(`docs/engine-port-plan.md`, "WaterCleaner settled"). It is a name and a sound section only, like Confetti and Dots.

## Settled from the binary
Slide Show registry layout: `KPSlideShowRegistryParser`, `KPSlideParserDelegate` and `KPSlideOptionsParserDelegate` take every value from the
text of child elements (`parser:didEndElement:value:topElement:`; the start handlers never read the attributes argument), so the
shell's child-element layout is the original's. The slide parser keeps only `pageIndex`, `pageName` and `documentName`.

## Blocked by missing evidence (not by missing work)
The original cannot run on this macOS and no sample files exist, so these stay as the best reading of the binary:
- `tSTL` styled-text fields (needs a saved document with styled text).
- Slide Show registry: the `advanceType` value strings and sound references. The binary holds only the element names (`advanceType` is a
  name constant in `FUN_00007664`; the only related strings are the `ManualAdvance` menu items), so no value can be read from it.
- Anaglyph mix (red from the first eye, green and blue from the second) and the microphone level scale.

## Not ported on purpose
iMovie HD, DV, iTunes and Slide Show To Go exports target applications and formats that no longer exist on current macOS.
