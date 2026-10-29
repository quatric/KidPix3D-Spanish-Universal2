// RFrameItem and RFrameCollectionView: the movie frame picker's grid of costume frames.
#import <Cocoa/Cocoa.h>

#define KPNoFrameSelected 0x7fffffff

@interface KPFrameItem : NSObject
- (instancetype)initWithId:(int)identifier libraryURL:(NSURL *)url image:(NSImage *)image title:(NSString *)title category:(NSString *)category;
- (int)identifier;
- (NSURL *)libraryURL;
- (NSString *)title;
- (NSString *)categoryName;
- (NSImage *)frameImage;
- (BOOL)isSelected;
- (void)setSelected:(BOOL)selected;
- (NSRect)frame;                                 // its cell in the collection view
- (void)setFrame:(NSRect)frame;
- (NSComparisonResult)compareTitles:(KPFrameItem *)other;   // case-insensitive, numbers by value
- (void)draw;
@end

@protocol KPFrameCollectionDataSource <NSObject>
- (NSUInteger)numberOfFrameItems;
- (KPFrameItem *)frameItemAtIndex:(NSUInteger)index;
@optional
- (void)doubleClickedItemAtIndex:(NSUInteger)index;
@end

@interface KPFrameCollectionView : NSView
@property(assign) id<KPFrameCollectionDataSource> dataSource;
@property(readonly) NSUInteger selectedItemIndex;
- (CGFloat)frameItemWidth;                       // 140 (152 when the system shows the wider titles)
- (CGFloat)frameItemHeight;                      // 112
- (NSUInteger)numberOfRows;
- (void)layout;                                  // places every item in the grid
- (NSRect)requiredFrame;
- (void)selectItemAtIndex:(NSUInteger)index;
@end

// RMovieFrameWindowController: the "pick a frame" window; one tab per category over a KPFrameCollectionView.
// Output keys follow the original's: RIsSelectedFrameKey, RSelectedFrameIdKey, RFrameLibraryURLKey (NSNull when none).
@interface KPMovieFramePicker : NSObject <KPFrameCollectionDataSource, NSTabViewDelegate>
- (instancetype)initWithFrameItems:(NSArray *)items categories:(NSArray *)categories;
- (NSWindow *)window;
- (NSArray *)framesWithCategoryName:(NSString *)name;     // "Other Frames" collects items without a category
- (NSArray *)selectedTabFrameItems;
- (void)selectTabNamed:(NSString *)name;                   // as the tab view does: clear, switch, select the first item
- (void)selectItemAtIndex:(NSUInteger)index;
- (void)addFrame:(id)sender;
- (void)cancel:(id)sender;
- (NSDictionary *)outputOptions;
- (NSInteger)runModal;                                     // 1 after Add, 0 after Cancel
@end
