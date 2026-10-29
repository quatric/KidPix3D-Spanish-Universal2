#import <Cocoa/Cocoa.h>
#import "../src/App/KPChooseFileDialog.h"

int main(void)
{
    int fails = 0;
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"kpchoose_test"];
        [[NSFileManager defaultManager] removeItemAtPath:dir error:nil];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        for (NSString *n in @[@"a.kpx", @"b.kpx"]) [@"not a template" writeToFile:[dir stringByAppendingPathComponent:n] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        KPChooseFileDialog *d = [[KPChooseFileDialog alloc] initWithTitle:@"Idea Machine" searchDirectory:[NSURL fileURLWithPath:dir isDirectory:YES]];
        if (![[d window].title isEqual:@"Idea Machine"]) { puts("FAIL title"); fails++; }
        if ([[d fileNamesList] count] != 2) { puts("FAIL list"); fails++; }
        if ([[d outputOptions] count]) { puts("FAIL options before choosing"); fails++; }
        NSURL *u = [NSURL fileURLWithPath:[dir stringByAppendingPathComponent:@"a.kpx"]];
        if ([d imageFromTemplateFileAtURL:u]) { puts("FAIL preview of a non-archive"); fails++; }
        [d selectRow:1];
        [d open:nil];
        if (![[[d selectedFileURL] lastPathComponent] isEqual:[d fileNamesList][1]] || ![[d outputOptions][@"selectedFileURL"] isEqual:[d selectedFileURL]]) { puts("FAIL selection"); fails++; }
        [d cancel:nil];
        if ([d selectedFileURL]) { puts("FAIL cancel clears"); fails++; }
        // a real template, when the original app is installed
        NSString *real = @"/Volumes/SSD/Applications/Originals (x86_64 backup)/KID PIX.app/Contents/Resources/compatibility.kpx";
        if ([[NSFileManager defaultManager] fileExistsAtPath:real]) {
            NSImage *im = [d imageFromTemplateFileAtURL:[NSURL fileURLWithPath:real]];
            printf("real template preview: %s\n", im ? "decoded" : "none (no tBMP 2)");
        }
        [[NSFileManager defaultManager] removeItemAtPath:dir error:nil];
    }
    puts(fails ? "kpchoosefiledialog FAILED" : "kpchoosefiledialog: all passed");
    return fails != 0;
}
