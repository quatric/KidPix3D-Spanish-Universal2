#!/bin/sh
# Lists symbols defined by more than one of src/Effects, src/Engine, src/QuickDraw sources (they link into one test binary).
cd "$(dirname "$0")/.." || exit 1
D=${TMPDIR:-/tmp}/kp3d_dups.$$
mkdir -p "$D"
for f in src/Effects/*.c src/Engine/*.c src/QuickDraw/*.c; do
    clang -arch arm64 -O0 -w -c "$f" -o "$D/$(echo "$f" | tr / _).o" 2>/dev/null
done
nm -g "$D"/*.o 2>/dev/null | awk '$2 == "T" || $2 == "D" || $2 == "S" || $2 == "B" {print $3}' | sort | uniq -d
rm -rf "$D"
