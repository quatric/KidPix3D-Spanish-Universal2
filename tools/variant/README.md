# Comparing an edition with 2.2.4

- `mhkdir.c`: lists an MHK archive's resources (type, id, length, FNV hash) with the port's reader, to diff two editions' archives:
  `clang -O2 -o build/mhkdir tools/variant/mhkdir.c src/MHK/MHK.c`.
- `sigmap.py`: maps 2.2.4's decompiled functions onto another i386 build by masked byte signatures (`docs/spanish-edition.md`).
