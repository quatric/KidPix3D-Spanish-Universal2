#import <Cocoa/Cocoa.h>
#import "../src/App/KPHighlightButton.h"

int main(void)
{
    int fails = 0;
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSImage *a = [[NSImage alloc] initWithSize:NSMakeSize(4, 4)], *b = [[NSImage alloc] initWithSize:NSMakeSize(4, 4)];
        KPHighlightButton *k = [[KPHighlightButton alloc] initWithFrame:NSMakeRect(0, 0, 40, 40)];
        k.image = a;
        k.highlightImage = b;
        if (k.image != a) { puts("FAIL rest image"); fails++; }
        [k mouseEntered:nil];
        if (k.image != b) { puts("FAIL hover image"); fails++; }
        [k mouseExited:nil];
        if (k.image != a) { puts("FAIL restored image"); fails++; }
        k.enabled = NO;
        [k mouseEntered:nil];
        if (k.image != a) { puts("FAIL disabled hover"); fails++; }
    }
    puts(fails ? "kphighlightbutton FAILED" : "kphighlightbutton: all passed");
    return fails != 0;
}
