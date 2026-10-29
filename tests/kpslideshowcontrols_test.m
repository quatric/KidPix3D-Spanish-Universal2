#import <Cocoa/Cocoa.h>
#import "../src/App/KPSlideShowControls.h"

int main(void)
{
    int fails = 0;
    @autoreleasepool {
        [NSApplication sharedApplication];
        KPSlideShowControls *c = [[KPSlideShowControls alloc] init];
        NSMutableArray *got = [NSMutableArray array];
        [c setEventsHandler:^(int e) { [got addObject:@(e)]; }];
        [c previousPushed:nil]; [c nextPushed:nil]; [c stopPushed:nil];
        NSArray *want = @[@1, @3, @2];
        if (![got isEqual:want]) { printf("FAIL events %s\n", [[got description] UTF8String]); fails++; }
        [c setControl:1 enabled:NO]; [c setControl:3 enabled:NO]; [c setControl:2 enabled:NO];
        int off = 0;
        for (NSView *v in c.panel.contentView.subviews) if (![(NSButton *)v isEnabled]) off++;
        if (off != 3) { printf("FAIL disabled %d (previous, next, and stop after pushing)\n", off); fails++; }
        [c setCanvasRect:NSMakeRect(100, 50, 400, 300)];
        if ((int)NSMidX(c.panel.frame) != 300) { puts("FAIL centring"); fails++; }
    }
    puts(fails ? "kpslideshowcontrols FAILED" : "kpslideshowcontrols: all passed");
    return fails != 0;
}
