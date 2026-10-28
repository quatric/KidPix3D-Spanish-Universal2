#!/bin/sh
# Builds and runs every QuickDraw shim test as arm64 and x86_64.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build
status=0
for t in qdrect qdregion qdpixmap qdgrafport qdgworld qdtext qdpicture qdevent qdwindow qdcontrol qdtextedit qdeventhandler; do
    clang -arch arm64 -arch x86_64 -Wall -o build/${t}_test tests/${t}_test.c src/QuickDraw/*.c \
        -framework CoreText -framework CoreGraphics -framework CoreFoundation || status=1
    for a in arm64 x86_64; do
        printf '%s %s: ' "$t" "$a"
        arch -$a build/${t}_test || status=1
    done
done
exit $status
