#import <Cocoa/Cocoa.h>
#import "../src/App/KPFrameCollection.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

@interface Src : NSObject <KPFrameCollectionDataSource> { @public NSMutableArray *items; NSInteger dbl; }
@end
@implementation Src
- (NSUInteger)numberOfFrameItems { return items.count; }
- (KPFrameItem *)frameItemAtIndex:(NSUInteger)i { return items[i]; }
- (void)doubleClickedItemAtIndex:(NSUInteger)i { dbl = (NSInteger)i; }
@end

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        Src *s = [[Src alloc] init];
        s->items = [NSMutableArray array];
        s->dbl = -1;
        for (int i = 0; i < 7; i++)
            [s->items addObject:[[KPFrameItem alloc] initWithId:i libraryURL:nil image:nil title:[NSString stringWithFormat:@"Frame %d", i + 1] category:@"Plain"]];
        KPFrameCollectionView *v = [[KPFrameCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 440, 100)];
        v.dataSource = s;
        [v layout];
        // 440 / 140 = 3 columns, 7 items -> 3 rows
        CHECK([v numberOfRows] == 3, "rows");
        CHECK(NSEqualRects([s->items[4] frame], NSMakeRect(140, 112, 140, 112)), "item 4 in row 1 col 1");
        CHECK([v requiredFrame].size.height == 336, "required height");
        CHECK(v.selectedItemIndex == KPNoFrameSelected, "nothing selected at first");
        [v selectItemAtIndex:2];
        CHECK([s->items[2] isSelected], "item 2 selected");
        [v selectItemAtIndex:5];
        CHECK(![s->items[2] isSelected] && [s->items[5] isSelected], "selection moves");
        [v setFrameSize:NSMakeSize(100, 100)];   // narrower than one cell: one column, no divide by zero
        CHECK([v numberOfRows] == 7, "one column when narrow");

        KPFrameItem *a = [[KPFrameItem alloc] initWithId:1 libraryURL:nil image:nil title:@"frame 10" category:nil];
        KPFrameItem *b = [[KPFrameItem alloc] initWithId:2 libraryURL:nil image:nil title:@"Frame 9" category:nil];
        CHECK([a compareTitles:b] == NSOrderedDescending, "numbers compare by value, case ignored");
    }
    @autoreleasepool {
        NSURL *u = [NSURL fileURLWithPath:@"/tmp/frames.klb"];
        NSArray *items = @[[[KPFrameItem alloc] initWithId:10 libraryURL:u image:nil title:@"A" category:@"Wood"],
                           [[KPFrameItem alloc] initWithId:11 libraryURL:u image:nil title:@"B" category:@"Wood"],
                           [[KPFrameItem alloc] initWithId:12 libraryURL:u image:nil title:@"C" category:@"Metal"],
                           [[KPFrameItem alloc] initWithId:13 libraryURL:u image:nil title:@"D" category:nil]];
        KPMovieFramePicker *p = [[KPMovieFramePicker alloc] initWithFrameItems:items categories:@[@"Wood", @"Metal", @"Other Frames"]];
        CHECK([[p framesWithCategoryName:@"Wood"] count] == 2, "Wood has two");
        CHECK([[p framesWithCategoryName:@"Other Frames"] count] == 1, "uncategorised go to Other Frames");
        CHECK([[p selectedTabFrameItems] count] == 2, "first tab shown");
        CHECK([[p outputOptions][@"RIsSelectedFrameKey"] boolValue] == NO && [p outputOptions][@"RFrameLibraryURLKey"] == [NSNull null], "nothing chosen yet");
        [p selectTabNamed:@"Metal"];
        [p addFrame:nil];
        NSDictionary *o = [p outputOptions];
        CHECK([o[@"RIsSelectedFrameKey"] boolValue] && [o[@"RSelectedFrameIdKey"] intValue] == 12 && [o[@"RFrameLibraryURLKey"] isEqual:u], "adds the first Metal frame");
        [p cancel:nil];
        CHECK(![[p outputOptions][@"RIsSelectedFrameKey"] boolValue], "cancel clears the choice");
    }
    puts(fails ? "kpframecollection FAILED" : "kpframecollection: all passed");
    return fails != 0;
}
