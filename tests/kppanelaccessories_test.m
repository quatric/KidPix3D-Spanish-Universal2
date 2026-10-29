#import <Cocoa/Cocoa.h>
#import "../src/App/KPPanelAccessories.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSDictionary *types = @{@"QuickTime Movie": @"mov", @"TIFF Picture": @"tiff"};
        KPExportAccessory *e = [[KPExportAccessory alloc] initWithTypes:types movieType:@"mov" dialogType:12];
        [e selectTypeTitle:@"TIFF Picture"];
        CHECK(![e isInclude3DEnabled] && ![e isMovieSettingsEnabled], "non-movie type greys all");
        [e selectTypeTitle:@"QuickTime Movie"];
        CHECK([e isInclude3DEnabled] && [e isMovieSettingsEnabled], "movie type enables all");
        [e setReduceMovieSize:YES]; [e setAddToITunes:YES]; [e setInclude3D:YES];
        NSDictionary *o = [e outputOptions];
        CHECK([o[@"reduceMovieSize"] boolValue] && [o[@"addToITunes"] boolValue] && [o[@"include3D"] boolValue] && [o[@"type"] isEqual:@"mov"], "export options");
        [e selectTypeTitle:@"TIFF Picture"];
        o = [e outputOptions];
        CHECK(![o[@"reduceMovieSize"] boolValue] && ![o[@"addToITunes"] boolValue] && ![o[@"include3D"] boolValue], "switching away clears the boxes");

        KPExportAccessory *m = [[KPExportAccessory alloc] initWithTypes:types movieType:@"mov" dialogType:2];
        [m selectTypeTitle:@"QuickTime Movie"];
        CHECK([m isMovieSettingsEnabled] && [m isInclude3DEnabled], "dialog type 2 leaves Include 3D alone");

        NSOpenPanel *p = [NSOpenPanel openPanel];
        KPImportSoundAccessory *s = [[KPImportSoundAccessory alloc] initWithPanel:p types:@{@"AIFF": @"aif", @"WAV": @"wav"}];
        CHECK([p.allowedFileTypes count] == 2, "all sound types at first");
        [s selectTypeAtIndex:3];
        CHECK([p.allowedFileTypes isEqual:@[@"wav"]], "WAV chosen");
        [s setAddToLibrary:YES];
        CHECK([[s outputOptions][@"addToLibrary"] boolValue], "sound add to library");

        KPCheckboxAccessory *g = [KPCheckboxAccessory garageBandAccessory], *t = [KPCheckboxAccessory saveAsTemplateAccessory];
        CHECK(![[g outputOptions][@"addToLibrary"] boolValue], "garageband default off");
        [t setChecked:YES];
        CHECK([[t outputOptions][@"addToIdeaMachine"] boolValue], "template checkbox");
    }
    puts(fails ? "kppanelaccessories FAILED" : "kppanelaccessories: all passed");
    return fails != 0;
}
