// The library browser of the console's tray, as the original shows its Backgrounds and Stickers trays: the categories (one library each) listed
// down the left panel under the tray's tabs, the chosen one's items as a grid of thumbnails in the right panel. A press on a category lists its
// items; a press on a thumbnail chooses it. The view is laid over the console (flipped, the console's coordinates) and covers the tray only.
#import <Cocoa/Cocoa.h>

@interface KPTrayBrowser : NSView
// listRect and gridRect are in the view's own coordinates.
- (instancetype)initWithFrame:(NSRect)frame listRect:(NSRect)listRect gridRect:(NSRect)gridRect;
@property(nonatomic, copy) NSArray<NSString *> *categories;
@property(nonatomic) NSInteger selectedCategory;
// The items of the selected category: their thumbnails (CGImageRef, as id) and names, the same length.
- (void)setThumbnails:(NSArray *)images names:(NSArray<NSString *> *)names;
@property(copy) void (^categoryHandler)(NSInteger category);
@property(copy) void (^itemHandler)(NSInteger item);
@property(nonatomic, readonly) NSInteger itemCount;
// The rectangle of item i in the view (scrolled), empty when it is scrolled out of the grid.
- (NSRect)rectForItem:(NSInteger)i;
- (NSRect)rectForCategory:(NSInteger)i;
@end
