#import "KPPaths.h"
#import "KPVideoRecording.h"
#import "HSQTKit.h"
#import <AVFoundation/AVFoundation.h>
#import "KPSheet.h"

NSString *const KPCaptureDeviceListDidUpdateNotification = @"KPCaptureDeviceListDidUpdateNotification";

NSString *KPVideoTimeString(NSTimeInterval seconds)
{
    if (seconds < 0) seconds = 0;
    int s = (int)(seconds + 0.5);
    return [NSString stringWithFormat:@"%d:%02d", s / 60, s % 60];
}

// ---- QTECaptureDeviceList

@implementation KPCaptureDeviceList {
    NSString *_mediaType;
    NSArray *_devices;
    NSMenu *_menu;
}

+ (instancetype)captureDeviceListForMediaType:(NSString *)mediaType
{
    static NSMutableDictionary *lists;
    if (!lists) lists = [[NSMutableDictionary alloc] init];
    KPCaptureDeviceList *l = lists[mediaType];
    if (!l) {
        l = [[[self alloc] init] autorelease];
        l->_mediaType = [mediaType copy];
        [l refresh];
        lists[mediaType] = l;
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:l selector:@selector(devicesChanged:) name:AVCaptureDeviceWasConnectedNotification object:nil];
        [nc addObserver:l selector:@selector(devicesChanged:) name:AVCaptureDeviceWasDisconnectedNotification object:nil];
    }
    return l;
}

- (NSString *)mediaType { return _mediaType; }
- (NSArray *)devices { return _devices; }

- (void)refresh
{
    NSMutableArray *list = [NSMutableArray array];
    for (QTCaptureDevice *d in [QTCaptureDevice inputDevicesWithMediaType:_mediaType])
        if ([d isConnected]) [list addObject:d];
    [_devices release];
    _devices = [list retain];
    [self rebuildMenu];
}

- (id)defaultDevice
{
    QTCaptureDevice *d = [QTCaptureDevice defaultInputDeviceWithMediaType:_mediaType];
    if (d && [_devices containsObject:d]) return d;
    return [_devices firstObject];
}

- (void)rebuildMenu
{
    if (!_menu) return;
    [_menu removeAllItems];
    for (QTCaptureDevice *d in _devices) {
        NSMenuItem *it = [_menu addItemWithTitle:[d localizedDisplayName] action:NULL keyEquivalent:@""];
        it.representedObject = d;
    }
    if (![_devices count]) {
        NSMenuItem *it = [_menu addItemWithTitle:@"None" action:NULL keyEquivalent:@""];
        it.enabled = NO;
    }
}

- (void)attachMenu:(NSMenu *)menu
{
    _menu = menu;
    [self rebuildMenu];
}

- (id)deviceForMenuItem:(NSMenuItem *)item { return item.representedObject; }

- (void)devicesChanged:(NSNotification *)n
{
    [self refresh];
    [[NSNotificationCenter defaultCenter] postNotificationName:KPCaptureDeviceListDidUpdateNotification object:self];
}

@end

// ---- RCountDownViewController

@implementation KPCountDown {
    NSView *_view;
    NSArray *_fields;       // 3, 2, 1
    NSTextField *_current, *_previous;
    BOOL _needToStop;
    NSTimer *_timer;
}
@synthesize delegate;

static NSColor *DimColor(void) { return [NSColor colorWithCalibratedRed:0.8886 green:0.3529 blue:0.3529 alpha:1]; }

- (NSView *)view { return _view; }

- (void)buildViewOfSize:(NSSize)size
{
    _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, size.width, size.height)];
    _view.wantsLayer = YES;
    _view.layer.backgroundColor = [[NSColor colorWithWhite:0 alpha:0.35] CGColor];
    NSMutableArray *f = [NSMutableArray array];
    const char *digits[] = {"3", "2", "1"};
    CGFloat w = size.width / 3;
    for (int i = 0; i < 3; i++) {
        NSTextField *t = [NSTextField labelWithString:[NSString stringWithUTF8String:digits[i]]];
        t.font = [NSFont boldSystemFontOfSize:size.height * 0.5];
        t.alignment = NSTextAlignmentCenter;
        t.frame = NSMakeRect(w * i, size.height * 0.2, w, size.height * 0.6);
        t.textColor = DimColor();
        [_view addSubview:t];
        [f addObject:t];
    }
    _fields = [f retain];
}

- (void)runInView:(NSView *)host
{
    if (!_view) [self buildViewOfSize:host.frame.size];
    for (NSTextField *t in _fields) t.textColor = DimColor();
    _current = _fields[0];
    _previous = nil;
    _needToStop = NO;
    [_view setFrameOrigin:NSZeroPoint];
    [_view setFrameSize:host.frame.size];
    [host addSubview:_view];
    [self installTimer];
}

- (void)installTimer
{
    [_timer invalidate];
    _timer = [NSTimer timerWithTimeInterval:1.0 target:self selector:@selector(timerFired:) userInfo:nil repeats:YES];
    for (NSString *m in @[NSDefaultRunLoopMode, NSModalPanelRunLoopMode, NSEventTrackingRunLoopMode])
        [[NSRunLoop currentRunLoop] addTimer:_timer forMode:m];
}

- (void)timerFired:(NSTimer *)t { [self tick]; }

- (void)tick
{
    if (_needToStop) {
        if ([delegate respondsToSelector:@selector(countDownWillEnd:)]) [delegate countDownWillEnd:self];
        [self stopRun];
        if ([delegate respondsToSelector:@selector(countDownDidEnd:)]) [delegate countDownDidEnd:self];
        return;
    }
    _previous.textColor = DimColor();
    _current.textColor = [NSColor whiteColor];
    _previous = _current;
    NSUInteger i = [_fields indexOfObject:_current];
    _current = (i + 1 < [_fields count]) ? _fields[i + 1] : nil;
    if (_previous && !_current) _needToStop = YES;
}

- (void)stopRun
{
    [_timer invalidate];
    _timer = nil;
    [_view removeFromSuperview];
}

- (NSInteger)currentNumber
{
    if (_needToStop) return 0;
    return _current ? 3 - (NSInteger)[_fields indexOfObject:_current] : 0;
}

@end

// ---- RVideoRecordingWindowController

@interface GuidelineView : NSView
@end

enum { FlagStarted = 1, FlagFinished = 2, FlagStopping = 4, FlagRecording = 8 };

@implementation KPVideoRecordingController {
    KPVideoImportHandler _handler;
    NSWindow *_window;
    NSBox *_previewBox;
    NSView *_placeholderView, *_guidelineView;
    QTCaptureView *_capturePreviewView;
    QTMovieView *_playbackView;
    NSButton *_recordButton, *_playbackButton, *_importButton, *_guidelineCheck;
    NSTextField *_playedTimeLabel, *_recordedTimeLabel;
    NSPopUpButton *_videoPopUp, *_audioPopUp;
    KPCaptureDeviceList *_videoList, *_audioList;
    KPCountDown *_countDown;
    QTCaptureDevice *_videoDevice, *_audioDevice;
    QTCaptureSession *_session;
    QTCaptureDeviceInput *_videoInput, *_audioInput;
    QTCaptureMovieFileOutput *_output;
    NSTimeInterval _startRecordTime;
    NSTimer *_timeTimer;
    NSURL *_movieURL;
    QTMovie *_movie;
    unsigned _flags;
}

- (instancetype)initWithImportHandler:(KPVideoImportHandler)handler
{
    if ((self = [super init])) {
        _handler = [handler copy];
        [self buildWindow];
    }
    return self;
}

- (NSWindow *)window { return _window; }

- (NSButton *)buttonTitled:(NSString *)t frame:(NSRect)f action:(SEL)a
{
    NSButton *b = [NSButton buttonWithTitle:t target:self action:a];
    b.frame = f;
    [_window.contentView addSubview:b];
    return b;
}

- (NSTextField *)labelAt:(NSRect)f text:(NSString *)t
{
    NSTextField *l = [NSTextField labelWithString:t];
    l.frame = f;
    [_window.contentView addSubview:l];
    return l;
}

- (void)buildWindow
{
    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 360, 420)
                                          styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                            backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"Record Video";
    _window.releasedWhenClosed = NO;
    _window.delegate = self;
    _previewBox = [[NSBox alloc] initWithFrame:NSMakeRect(20, 160, 320, 240)];
    _previewBox.boxType = NSBoxCustom;
    _previewBox.titlePosition = NSNoTitle;
    _previewBox.borderWidth = 1;
    _previewBox.contentViewMargins = NSZeroSize;
    _previewBox.fillColor = [NSColor blackColor];
    [_window.contentView addSubview:_previewBox];
    NSTextField *ph = [NSTextField labelWithString:@"Press Record to start the camera"];
    ph.textColor = [NSColor whiteColor];
    ph.alignment = NSTextAlignmentCenter;
    ph.frame = NSMakeRect(0, 110, 320, 20);
    ph.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin | NSViewMaxYMargin;
    _placeholderView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 240)];
    [_placeholderView addSubview:ph];
    [_previewBox setContentView:_placeholderView];

    [self labelAt:NSMakeRect(20, 130, 50, 17) text:@"Video"];
    _videoPopUp = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(70, 126, 270, 25) pullsDown:NO];
    [_videoPopUp setTarget:self];
    [_videoPopUp setAction:@selector(videoDevicePopUpChanged:)];
    [_window.contentView addSubview:_videoPopUp];
    [self labelAt:NSMakeRect(20, 100, 50, 17) text:@"Audio"];
    _audioPopUp = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(70, 96, 270, 25) pullsDown:NO];
    [_audioPopUp setTarget:self];
    [_audioPopUp setAction:@selector(audioDevicePopUpChanged:)];
    [_window.contentView addSubview:_audioPopUp];

    _recordButton = [self buttonTitled:KPLocalized(@"HintStrings.169", @"Record") frame:NSMakeRect(20, 60, 80, 28) action:@selector(toggleRecord:)];
    _playbackButton = [self buttonTitled:KPLocalized(@"HintStrings.171", @"Play") frame:NSMakeRect(104, 60, 70, 28) action:@selector(togglePlayback:)];
    _recordedTimeLabel = [self labelAt:NSMakeRect(182, 66, 50, 17) text:@"0:00"];
    _playedTimeLabel = [self labelAt:NSMakeRect(236, 66, 50, 17) text:@"0:00"];
    _playedTimeLabel.hidden = YES;
    _guidelineCheck = [NSButton checkboxWithTitle:@"Costume frame guideline" target:self action:@selector(toggleGuideline:)];
    _guidelineCheck.frame = NSMakeRect(20, 34, 200, 18);
    [_window.contentView addSubview:_guidelineCheck];
    _importButton = [self buttonTitled:KPLocalized(@"Import", @"Import") frame:NSMakeRect(180, 8, 80, 28) action:@selector(import:)];
    _importButton.keyEquivalent = @"\r";
    [self buttonTitled:@"Cancel" frame:NSMakeRect(264, 8, 80, 28) action:@selector(cancel:)];
    _recordButton.enabled = YES;
    _playbackButton.enabled = NO;
    _importButton.enabled = NO;
    [self windowDidLoad];
}

- (void)setTimeInterval:(NSTimeInterval)t forTextField:(NSTextField *)f { f.stringValue = KPVideoTimeString(t); }

- (void)windowDidLoad
{
    [self setTimeInterval:0 forTextField:_recordedTimeLabel];
    [self setTimeInterval:0 forTextField:_playedTimeLabel];
    _videoList = [[KPCaptureDeviceList captureDeviceListForMediaType:AVMediaTypeVideo] retain];
    _audioList = [[KPCaptureDeviceList captureDeviceListForMediaType:AVMediaTypeAudio] retain];
    [_videoList attachMenu:_videoPopUp.menu];
    [_audioList attachMenu:_audioPopUp.menu];
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(deviceListDidUpdate:) name:KPCaptureDeviceListDidUpdateNotification object:nil];
    [self selectDefaultVideoCaptureDevice];
    [self selectDefaultAudioCaptureDevice];
}

- (void)deviceListDidUpdate:(NSNotification *)n
{
    if (n.object == _videoList) [self selectDefaultVideoCaptureDevice];
    else if (n.object == _audioList) [self selectDefaultAudioCaptureDevice];
}

- (void)selectDefaultVideoCaptureDevice
{
    id d = [_videoList defaultDevice];
    NSInteger i = d ? [_videoPopUp indexOfItemWithRepresentedObject:d] : -1;
    if (i >= 0) [_videoPopUp selectItemAtIndex:i];
    [self setVideoCaptureDevice:d];
}

- (void)selectDefaultAudioCaptureDevice
{
    id d = [_audioList defaultDevice];
    NSInteger i = d ? [_audioPopUp indexOfItemWithRepresentedObject:d] : -1;
    if (i >= 0) [_audioPopUp selectItemAtIndex:i];
    [self setAudioCaptureDevice:d];
}

- (void)videoDevicePopUpChanged:(id)sender { [self setVideoCaptureDevice:[_videoList deviceForMenuItem:_videoPopUp.selectedItem]]; }
- (void)audioDevicePopUpChanged:(id)sender { [self setAudioCaptureDevice:[_audioList deviceForMenuItem:_audioPopUp.selectedItem]]; }

// The session takes the chosen camera and microphone; the preview runs whenever a camera is attached.
- (void)setVideoCaptureDevice:(QTCaptureDevice *)device
{
    if (device == _videoDevice) return;
    [self stopPreview];
    if (_videoInput) { [_session removeInput:_videoInput]; [_videoInput release]; _videoInput = nil; }
    [_videoDevice release];
    _videoDevice = [device retain];
    if (device && [self captureSession]) {
        NSError *e = nil;
        QTCaptureDeviceInput *in = [[QTCaptureDeviceInput alloc] initWithDevice:device];
        if ([_session addInput:in error:&e]) _videoInput = in; else [in release];
    }
    if (_videoInput && [_window isVisible]) [self startPreview];
}

- (void)setAudioCaptureDevice:(QTCaptureDevice *)device
{
    if (device == _audioDevice) return;
    if (_audioInput) { [_session removeInput:_audioInput]; [_audioInput release]; _audioInput = nil; }
    [_audioDevice release];
    _audioDevice = [device retain];
    if (device && [self captureSession]) {
        NSError *e = nil;
        QTCaptureDeviceInput *in = [[QTCaptureDeviceInput alloc] initWithDevice:device];
        if ([_session addInput:in error:&e]) _audioInput = in; else [in release];
    }
}

- (QTCaptureSession *)captureSession
{
    if (!_session) {
        _session = [[QTCaptureSession alloc] init];
        _output = [[QTCaptureMovieFileOutput alloc] init];
        [_output setMaximumRecordedDuration:QTMakeTimeWithTimeInterval(600)];
        NSError *e = nil;
        if (![_session addOutput:_output error:&e]) {
            [_output release]; _output = nil;
            [_session release]; _session = nil;
        }
    }
    return _session;
}

- (void)startPreview
{
    if (!_videoDevice || ![_videoDevice isConnected] || [_videoDevice isInUseByAnotherApplication] || ![self captureSession]) return;
    if (!_capturePreviewView) {
        _capturePreviewView = [[QTCaptureView alloc] initWithFrame:NSMakeRect(0, 0, 320, 240)];
        _capturePreviewView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [_capturePreviewView setCaptureSession:_session];
        [_capturePreviewView setPreservesAspectRatio:NO];
    }
    [_session startRunning];
    if ([_session isRunning]) [_previewBox setContentView:_capturePreviewView];
}

- (void)stopPreview
{
    if ([_session isRunning]) [_session stopRunning];
    if (_previewBox.contentView == _capturePreviewView && _capturePreviewView) [_previewBox setContentView:_placeholderView];
}

- (void)toggleGuideline:(id)sender
{
    // The guideline is the outline of the costume frame drawn over the picture.
    if ([_guidelineCheck state] == NSControlStateValueOn) {
        _guidelineView = [[GuidelineView alloc] initWithFrame:_previewBox.frame];
        [_window.contentView addSubview:_guidelineView positioned:NSWindowAbove relativeTo:_previewBox];
    } else {
        [_guidelineView removeFromSuperview];
        [_guidelineView release];
        _guidelineView = nil;
    }
}

// ---- recording

- (void)validateStartRecordButton { _recordButton.enabled = [_session isRunning] || _flags & FlagRecording; }

- (void)toggleRecord:(id)sender
{
    if (_flags & FlagRecording) {
        [self finishRecord];
        [self validateStartRecordButton];
        return;
    }
    if (_previewBox.contentView == _playbackView && _playbackView) [self finishPlaybackAndStartPreview:YES];
    if (![_session isRunning]) { [self startPreview]; }
    if (![_session isRunning]) return;
    if (!_countDown) { _countDown = [[KPCountDown alloc] init]; _countDown.delegate = self; }
    if (_movieURL) {
        if (_movie) {
            [[NSNotificationCenter defaultCenter] removeObserver:self name:QTMovieDidEndNotification object:_movie];
            [_movie release]; _movie = nil;
        }
    } else {
        char path[1024];
        snprintf(path, sizeof path, "%sXXXXXXXX.mov", NSTemporaryDirectory().fileSystemRepresentation);
        int fd = mkstemps(path, 4);
        if (fd < 0) return;
        close(fd);
        unlink(path);
        _movieURL = [[NSURL fileURLWithPath:[NSString stringWithUTF8String:path]] retain];
    }
    _flags |= FlagRecording;
    _recordButton.enabled = NO;
    _playbackButton.enabled = NO;
    _importButton.enabled = NO;
    [_countDown runInView:_previewBox.contentView];
}

- (void)countDownDidEnd:(KPCountDown *)cd
{
    if (![_session isRunning]) { _flags &= ~FlagRecording; [self validateStartRecordButton]; return; }
    [_output setDelegate:self];
    _flags &= ~(FlagStarted | FlagFinished);
    [_output recordToOutputFileURL:_movieURL bufferDestination:QTCaptureFileOutputBufferDestinationNewFile];
    _recordButton.title = KPLocalized(@"HintStrings.170", @"Stop");
    _recordButton.enabled = YES;
    [_window makeFirstResponder:_recordButton];
    _startRecordTime = [NSDate timeIntervalSinceReferenceDate];
    [self setTimeInterval:0 forTextField:_recordedTimeLabel];
    [self installTimeUpdateTimerWithSelector:@selector(recordedTimeUpdateTimerFired:)];
    _flags |= FlagRecording;
}

- (void)captureOutput:(QTCaptureFileOutput *)o didStartRecordingToOutputFileAtURL:(NSURL *)u forConnections:(NSArray *)c { _flags |= FlagStarted; }
- (void)captureOutput:(QTCaptureFileOutput *)o didFinishRecordingToOutputFileAtURL:(NSURL *)u forConnections:(NSArray *)c dueToError:(NSError *)e { _flags |= FlagFinished; }

- (void)installTimeUpdateTimerWithSelector:(SEL)sel
{
    [self uninstallTimeUpdateTimer];
    _timeTimer = [NSTimer timerWithTimeInterval:0.1 target:self selector:sel userInfo:nil repeats:YES];
    for (NSString *m in @[NSDefaultRunLoopMode, NSModalPanelRunLoopMode, NSEventTrackingRunLoopMode])
        [[NSRunLoop currentRunLoop] addTimer:_timeTimer forMode:m];
}

- (void)uninstallTimeUpdateTimer { [_timeTimer invalidate]; _timeTimer = nil; }

- (void)recordedTimeUpdateTimerFired:(NSTimer *)t
{
    [self setTimeInterval:[NSDate timeIntervalSinceReferenceDate] - _startRecordTime forTextField:_recordedTimeLabel];
}

- (void)playedTimeUpdateTimerFired:(NSTimer *)t
{
    QTTime now = [_movie currentTime];
    if (now.timeScale) [self setTimeInterval:(NSTimeInterval)now.timeValue / now.timeScale forTextField:_playedTimeLabel];
}

// Stops the file output, waiting for the didFinish callback, and gives the recorded length.
- (QTTime)stopRecord
{
    _flags |= FlagStopping;
    [_session stopRunning];
    [_output recordToOutputFileURL:nil bufferDestination:QTCaptureFileOutputBufferDestinationOldFile];
    while ((_flags & (FlagStarted | FlagFinished)) == FlagStarted)
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    [_session startRunning];
    _flags &= ~FlagStopping;
    QTTime d = [_output recordedDuration];
    [_output setDelegate:nil];
    _flags &= ~FlagRecording;
    return d;
}

- (void)finishRecord
{
    [self uninstallTimeUpdateTimer];
    QTTime d = [self stopRecord];
    if (d.timeScale) [self setTimeInterval:(NSTimeInterval)d.timeValue / d.timeScale forTextField:_recordedTimeLabel];
    NSError *e = nil;
    [_movie release];
    _movie = [[QTMovie movieWithURL:_movieURL error:&e] retain];
    if (_movie) [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(movieDidEnd:) name:QTMovieDidEndNotification object:_movie];
    _recordButton.title = KPLocalized(@"HintStrings.169", @"Record");
    _playbackButton.enabled = _movie != nil;
    _importButton.enabled = _movie != nil;
}

// ---- playback

- (void)togglePlayback:(id)sender
{
    if (_previewBox.contentView == _playbackView && _playbackView) [self finishPlaybackAndStartPreview:YES];
    else [self startPlayback];
}

- (void)startPlayback
{
    if (!_movie) return;
    if (!_playbackView) {
        _playbackView = [[QTMovieView alloc] initWithFrame:NSMakeRect(0, 0, 320, 240)];
        _playbackView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [_playbackView setPreservesAspectRatio:NO];
        [_playbackView setControllerVisible:NO];
        [_playbackView setEditable:NO];
    }
    if ([_session isRunning]) [self stopPreview];
    [_playbackView setMovie:_movie];
    [_previewBox setContentView:_playbackView];
    [_playbackView gotoBeginning:self];
    [_playbackView play:self];
    _playbackButton.title = KPLocalized(@"HintStrings.170", @"Stop");
    [self setTimeInterval:0 forTextField:_playedTimeLabel];
    _playedTimeLabel.hidden = NO;
    [self installTimeUpdateTimerWithSelector:@selector(playedTimeUpdateTimerFired:)];
}

- (void)finishPlaybackAndStartPreview:(BOOL)restart
{
    [self playedTimeUpdateTimerFired:_timeTimer];
    [self uninstallTimeUpdateTimer];
    _playedTimeLabel.hidden = YES;
    [_playbackView pause:self];
    if (restart) {
        [self startPreview];
        if (_previewBox.contentView != _playbackView) goto done;
    }
    [_previewBox setContentView:_placeholderView];
done:
    [_playbackView setMovie:nil];
    _playbackButton.title = KPLocalized(@"HintStrings.171", @"Play");
}

- (void)movieDidEnd:(NSNotification *)n
{
    if (_previewBox.contentView == _playbackView) [self finishPlaybackAndStartPreview:YES];
}

// ---- finishing

- (void)import:(id)sender
{
    if (_movieURL && _handler) _handler(_movieURL, _guidelineCheck.state == NSControlStateValueOn);
    [self finishWindowWithCode:1];
}

- (void)cancel:(id)sender { [self finishWindowWithCode:0]; }

- (void)finishWindowWithCode:(NSInteger)code
{
    if (_previewBox.contentView != _playbackView || !_playbackView) {
        if ([_session isRunning]) {
            if (_flags & FlagRecording) { [self uninstallTimeUpdateTimer]; [self stopRecord]; }
            [self stopPreview];
        }
        [_previewBox setContentView:_placeholderView];
    } else {
        [self uninstallTimeUpdateTimer];
        [_playbackView pause:self];
    }
    if (_movieURL) {
        _importButton.enabled = NO;
        [self setTimeInterval:0 forTextField:_recordedTimeLabel];
        [[NSFileManager defaultManager] removeItemAtURL:_movieURL error:nil];   // the handler has copied what it wants
        [_movieURL release]; _movieURL = nil;
    }
    if ([NSApp modalWindow] == _window) [NSApp stopModalWithCode:code];
    [_window orderOut:nil];
}

- (void)windowWillClose:(NSNotification *)n
{
    if ([NSApp modalWindow] == _window) [self finishWindowWithCode:0];
}

- (void)runModal
{
    [_window center];
    [self startPreview];
    KPRunWindowSheet(_window);
}

@end

@implementation GuidelineView
- (void)drawRect:(NSRect)r
{
    [[NSColor colorWithWhite:1 alpha:0.9] set];
    NSBezierPath *p = [NSBezierPath bezierPathWithOvalInRect:NSInsetRect(self.bounds, 70, 20)];
    CGFloat dash[2] = {6, 4};
    [p setLineDash:dash count:2 phase:0];
    p.lineWidth = 2;
    [p stroke];
}
- (NSView *)hitTest:(NSPoint)p { return nil; }
@end
