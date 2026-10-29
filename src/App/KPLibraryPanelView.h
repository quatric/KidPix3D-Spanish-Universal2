// Hosts a RLibraryPanel (the library panels' tabs, rows and scroll bar on the QuickDraw shim) in a view: the view draws the panel into a
// QuickDraw pixel map and shows it, and every press and key goes through the Event Manager shim: the view posts it into the QDEvent
// queue (global coordinates: the panel window's content sits at (40, 40) of the desktop) and then drains the queue into the panel.
#import <Cocoa/Cocoa.h>
#include "../Engine/RLibraryPanel.h"

@interface KPLibraryPanelView : NSView
// One tab per title (at least two, at most RLIB_MAX_TABS), tab t showing the items of category categories[t].
- (instancetype)initWithList:(RLibraryList *)list categories:(const int *)categories tabTitles:(NSArray<NSString *> *)titles
                      onChoose:(void (^)(int itemIndex))choose;
@property (nonatomic, readonly) RLibraryPanel *panel;
// Whether the tab strip is drawn with the original's art (Tp.MHK was found), else with plain QuickDraw shapes.
@property (nonatomic, readonly) BOOL hasChrome;
// Whether a two-tab panel has the original's stacked handles at its right edge (RLibraryPanelUseHandles).
@property (nonatomic, readonly) BOOL hasHandles;
// The RButton state of handle 0 or 1 (RButtonState*: the current tab is locked), -1 without handles.
- (int)handleState:(int)handle;
// Hands every queued event to the panel; returns how many it took.
- (int)drainEvents;
@end
