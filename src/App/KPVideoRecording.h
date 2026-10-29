// The camera video recording window (the original's RVideoRecordingWindowController, RCountDownViewController and QTECaptureDeviceList),
// rebuilt on HSQTKit's QTKit-on-AVFoundation shim.
#import <Cocoa/Cocoa.h>

extern NSString *const KPCaptureDeviceListDidUpdateNotification;

// QTECaptureDeviceList: the capture devices of one media type, kept in step with plug/unplug and mirrored into a popup's menu.
@interface KPCaptureDeviceList : NSObject
+ (instancetype)captureDeviceListForMediaType:(NSString *)mediaType;
- (NSString *)mediaType;
- (NSArray *)devices;                       // connected QTCaptureDevices
- (id)defaultDevice;                        // the system default when listed, else the first
- (void)attachMenu:(NSMenu *)menu;          // one item per device (representedObject = device); "None" when empty
- (id)deviceForMenuItem:(NSMenuItem *)item;
- (void)refresh;
@end

@protocol KPCountDownDelegate;

// RCountDownViewController: shows 3, 2, 1 one a second over a view, then tells its delegate to start.
@interface KPCountDown : NSObject
@property(assign) id<KPCountDownDelegate> delegate;
@property(readonly) NSView *view;
- (void)runInView:(NSView *)host;
- (void)tick;                               // one second of the timer (public for tests)
- (void)stopRun;
- (NSInteger)currentNumber;                 // 3, 2, 1, or 0 once finished
@end

@protocol KPCountDownDelegate <NSObject>
@optional
- (void)countDownWillEnd:(KPCountDown *)countDown;
- (void)countDownDidEnd:(KPCountDown *)countDown;
@end

// "m:ss" as the window's time labels show it.
NSString *KPVideoTimeString(NSTimeInterval seconds);

// Called by Import with the recorded movie file and whether the costume-frame guideline was on.
typedef void (^KPVideoImportHandler)(NSURL *movie, BOOL costumeFrameGuideline);

@interface KPVideoRecordingController : NSObject <KPCountDownDelegate, NSWindowDelegate>
- (instancetype)initWithImportHandler:(KPVideoImportHandler)handler;
- (void)runModal;
- (NSWindow *)window;
- (void)finishWindowWithCode:(NSInteger)code;
@end
