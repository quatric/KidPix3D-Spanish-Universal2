#import "KPSplash.h"
#import "../MHK/MHK.h"
#import "../MHK/MHKPlayer.h"
#import "KPSoundPlayer.h"

@interface KPSplashView : NSView
@property(assign) CGImageRef picture;
@property(assign) KPSplash *owner;
@property(assign) BOOL letterbox;
@end
@implementation KPSplashView
@synthesize picture = _frame, owner, letterbox;
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isFlipped { return NO; }
- (void)drawRect:(NSRect)r
{
    CGContextRef c = [[NSGraphicsContext currentContext] CGContext];
    if (!letterbox) {
        if (_frame) CGContextDrawImage(c, self.bounds, _frame);
        return;
    }
    [[NSColor blackColor] setFill];
    NSRectFill(self.bounds);
    if (!_frame) return;
    CGFloat iw = CGImageGetWidth(_frame), ih = CGImageGetHeight(_frame);
    CGFloat k = MIN(1.0, MIN(self.bounds.size.width / iw, self.bounds.size.height / ih));
    CGContextDrawImage(c, NSMakeRect((self.bounds.size.width - iw * k) / 2, (self.bounds.size.height - ih * k) / 2, iw * k, ih * k), _frame);
}
- (void)mouseDown:(NSEvent *)e { [owner close]; }
- (void)keyDown:(NSEvent *)e { [owner close]; }
@end

@implementation KPSplash {
    MHKArchive *_archive;
    MHKPlayer *_player;
    NSWindow *_window;
    KPSplashView *_view;
    NSTimer *_timer;
    NSUInteger _index;
    KPSoundPlayer *_sound;
    BOOL _closed;
    BOOL _fullScreen;
}
@synthesize completion, currentFrame = _index, fullScreen = _fullScreen;

+ (instancetype)splashWithResourcesPath:(NSString *)resources
{
    MHKArchive *a = MHKArchiveOpen([[resources stringByAppendingPathComponent:@"en.lproj/Data/Splash.MHK"] fileSystemRepresentation]);
    if (!a) return nil;
    MHKPlayer *p = MHKPlayerCreate(a, 1001);
    if (!p) { MHKArchiveClose(a); return nil; }
    KPSplash *s = [[[self alloc] init] autorelease];
    s->_archive = a;
    s->_player = p;
    CGSize size = MHKPlayerSize(p);
    s->_view = [[KPSplashView alloc] initWithFrame:NSMakeRect(0, 0, size.width, size.height)];
    s->_view.owner = s;
    s->_window = [[NSWindow alloc] initWithContentRect:s->_view.frame styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    s->_window.releasedWhenClosed = NO;
    s->_window.contentView = s->_view;
    s->_window.backgroundColor = [NSColor colorWithCalibratedWhite:0.85 alpha:1];
    s->_window.level = NSFloatingWindowLevel;
    [s->_window center];
    [s drawCurrentFrame];
    return s;
}

- (NSUInteger)frameCount { return _player ? MHKPlayerFrameCount(_player) : 0; }
- (NSWindow *)window { return _window; }

- (void)drawCurrentFrame
{
    CGSize s = MHKPlayerSize(_player);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(NULL, (size_t)s.width, (size_t)s.height, 8, 0, cs, kCGImageAlphaPremultipliedLast);
    MHKPlayerDrawFrame(_player, (uint32_t)_index, c);
    CGImageRef img = CGBitmapContextCreateImage(c);
    CGContextRelease(c); CGColorSpaceRelease(cs);
    CGImageRelease(_view.picture);
    _view.picture = img;
    [_view setNeedsDisplay:YES];
}

- (void)setFullScreen:(BOOL)on
{
    _fullScreen = on;
    _view.letterbox = on;
    if (on) {
        NSScreen *screen = [NSScreen mainScreen];
        [_window setFrame:screen.frame display:NO];
        [_view setFrame:NSMakeRect(0, 0, screen.frame.size.width, screen.frame.size.height)];
        _window.backgroundColor = [NSColor blackColor];
        _window.level = NSScreenSaverWindowLevel;
    }
    [_view setNeedsDisplay:YES];
}

- (void)show
{
    [_window makeKeyAndOrderFront:nil];
    if (!getenv("KP3D_NOSOUND")) {
        _sound = [[KPSoundPlayer alloc] init];
        [_sound playSound:1000 fromArchive:_archive];
    }
    uint32_t tempo = MHKPlayerTempo(_player);
    _timer = [[NSTimer scheduledTimerWithTimeInterval:1.0 / MAX(1.0, (tempo ? tempo : 90) / 3.0) target:self selector:@selector(stepFrame) userInfo:nil repeats:YES] retain];
}

- (void)stepFrame
{
    if (_closed) return;
    if (_index + 1 >= self.frameCount) { [self close]; return; }
    _index++;
    [self drawCurrentFrame];
}

- (void)close
{
    if (_closed) return;
    _closed = YES;
    [_timer invalidate];
    [_timer release]; _timer = nil;
    [_window orderOut:nil];
    void (^done)(void) = completion;
    if (done) done();
}

- (void)dealloc
{
    [_timer invalidate]; [_timer release];
    CGImageRelease(_view.picture);
    [_view release]; [_window release]; [_sound release];
    if (_player) MHKPlayerFree(_player);
    if (_archive) MHKArchiveClose(_archive);
    [completion release];
    [super dealloc];
}
@end
