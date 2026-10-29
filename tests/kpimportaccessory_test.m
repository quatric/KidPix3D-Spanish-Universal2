#import <Cocoa/Cocoa.h>
#import "../src/App/KPImportAccessory.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSSize cv = NSMakeSize(600, 400);
        NSRect r = [KPImportAccessory destinationForImageSize:NSMakeSize(100, 100) canvasSize:cv mode:KPImportStretch];
        CHECK(NSEqualRects(r, NSMakeRect(0, 0, 600, 400)), "stretch fills the canvas");
        r = [KPImportAccessory destinationForImageSize:NSMakeSize(100, 100) canvasSize:cv mode:KPImportFit];
        CHECK(NSEqualRects(r, NSMakeRect(100, 0, 400, 400)), "fit keeps the aspect, centred");
        r = [KPImportAccessory destinationForImageSize:NSMakeSize(1200, 400) canvasSize:cv mode:KPImportFit];
        CHECK(NSEqualRects(r, NSMakeRect(0, 100, 600, 200)), "fit a wide picture");
        r = [KPImportAccessory destinationForImageSize:NSMakeSize(100, 50) canvasSize:cv mode:KPImportCenter];
        CHECK(NSEqualRects(r, NSMakeRect(250, 175, 100, 50)), "centre at original size");

        NSOpenPanel *p = [NSOpenPanel openPanel];
        NSDictionary *types = @{@"PNG": @"png", @"JPEG": @"jpg"};
        KPImportAccessory *a = [[KPImportAccessory alloc] initWithPanel:p types:types canvasSize:cv];
        CHECK([[a view] subviews].count > 6, "accessory view built");
        CHECK([a importMode] == 0 && ![a isNeedToAddToLibrary], "defaults");
        CHECK([p.allowedFileTypes count] == 2, "all types allowed at first");
        [a selectTypeAtIndex:2];     // item 0 all, 1 separator, 2 = JPEG (sorted)
        CHECK([p.allowedFileTypes isEqual:@[@"jpg"]], "one type chosen");
        [a selectTypeAtIndex:0];
        CHECK([p.allowedFileTypes count] == 2, "back to all types");

        NSImage *img = [[NSImage alloc] initWithSize:NSMakeSize(50, 50)];
        [img lockFocus]; [[NSColor redColor] set]; NSRectFill(NSMakeRect(0, 0, 50, 50)); [img unlockFocus];
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"kpimport_test.png"];
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithData:[img TIFFRepresentation]];
        [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:path atomically:YES];
        [a openPanelSelectionDidChangeToURL:[NSURL fileURLWithPath:path]];
        CHECK(NSEqualSizes([[a previewImage] size], cv), "preview is canvas sized");
        [a setImportMode:KPImportRepeat];
        CHECK([a previewImage] != nil && [[a outputOptions][@"importMode"] intValue] == 3, "repeat mode");
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    }
    puts(fails ? "kpimportaccessory FAILED" : "kpimportaccessory: all passed");
    return fails != 0;
}
