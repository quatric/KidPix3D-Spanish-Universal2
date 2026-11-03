// KPCursors: the colour cursors of General.MHK decode with their hot spots; the tool names map to the cursors the pictures show.
#import "../src/App/KPCursors.h"
static int fails;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL %s\n", m); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        CHECK([KPCursors cursorIDForToolNamed:@"Pencil"] == 10003 && [KPCursors cursorIDForToolNamed:@"Fill"] == 10007, "ids");
        CHECK([KPCursors cursorIDForToolNamed:@"Smear"] == 10010 && [KPCursors cursorIDForToolNamed:@"Rainbow"] == 10015, "mixer and brush ids");
        CHECK([KPCursors cursorIDForToolNamed:@"Dropper"] == 10006, "the eye dropper's cursor id");
        CHECK([KPCursors cursorIDForToolNamed:@"Grab"] == 10009 && [KPCursors cursorIDForToolNamed:@"Hand"] == 10008, "the hands' ids");
        const char *res = getenv("KP3D_RESOURCES");
        if (!res) { puts("kpcursors: archive checks skipped (no KP3D_RESOURCES)"); return fails != 0; }
        NSString *r = [NSString stringWithUTF8String:res];
        NSCursor *bucket = [KPCursors cursorWithID:10007 resourcesPath:r];
        CHECK(bucket != nil && NSEqualPoints(bucket.hotSpot, NSMakePoint(0, 17)) && bucket.image.size.width == 32, "the bucket: 32 x 32, hot spot (0, 17)");
        CHECK([KPCursors cursorForToolNamed:@"Dropper" resourcesPath:r] != nil, "the dropper cursor decodes");
        CHECK([KPCursors cursorForToolNamed:@"Grab" resourcesPath:r] != nil && [KPCursors cursorForToolNamed:@"Help" resourcesPath:r] != nil, "the grab hand and help cursors decode");
        NSCursor *pencil = [KPCursors cursorWithID:10003 resourcesPath:r];
        CHECK(pencil != nil && NSEqualPoints(pencil.hotSpot, NSMakePoint(2, 28)), "the two picture pencil, hot spot (2, 30) moved onto its lead (2, 28)");
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithData:[bucket.image TIFFRepresentation]];
        int opaque = 0;
        for (int y = 0; y < 32; y++) for (int x = 0; x < 32; x++) if ([[rep colorAtX:x y:y] alphaComponent] > 0.5) opaque++;
        CHECK(opaque > 150 && opaque < 900, "the bucket has a shape");
        CHECK([KPCursors cursorWithID:10012 resourcesPath:r] == nil, "a 1 bit cursor is not read");
        CHECK([KPCursors cursorWithID:5 resourcesPath:r] == nil, "a missing id");
        CHECK([KPCursors cursorForToolNamed:@"Text" resourcesPath:r] != nil, "the text cursor");
    }
    puts(fails ? "kpcursors FAILED" : "kpcursors: all passed");
    return fails != 0;
}
