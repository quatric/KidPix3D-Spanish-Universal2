#import "KPMediaKit.h"

@implementation KPCGImageRep {
    CGImageRef _image;
}

- (instancetype)initWithCGImage:(CGImageRef)image
{
    if ((self = [super init])) {
        _image = CGImageRetain(image);
        self.size = NSMakeSize(CGImageGetWidth(image), CGImageGetHeight(image));
        self.pixelsWide = (NSInteger)CGImageGetWidth(image);
        self.pixelsHigh = (NSInteger)CGImageGetHeight(image);
        self.bitsPerSample = (NSInteger)CGImageGetBitsPerComponent(image);
        CGImageAlphaInfo a = CGImageGetAlphaInfo(image);
        self.alpha = !(a == kCGImageAlphaNone || a == kCGImageAlphaNoneSkipFirst || a == kCGImageAlphaNoneSkipLast);
    }
    return self;
}

- (CGImageRef)cgImage { return _image; }

- (BOOL)drawInRect:(NSRect)r
{
    if (!_image) return NO;
    CGContextRef c = [[NSGraphicsContext currentContext] CGContext];
    CGContextDrawImage(c, NSRectToCGRect(r), _image);
    return YES;
}

- (BOOL)draw { return [self drawInRect:NSMakeRect(0, 0, self.size.width, self.size.height)]; }
- (BOOL)drawAtPoint:(NSPoint)p { return [self drawInRect:NSMakeRect(p.x, p.y, self.size.width, self.size.height)]; }

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)c
{
    NSBitmapImageRep *r = [[[NSBitmapImageRep alloc] initWithCGImage:_image] autorelease];
    [c encodeObject:[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}] forKey:@"png"];
}

- (instancetype)initWithCoder:(NSCoder *)c
{
    NSData *d = [c decodeObjectOfClass:[NSData class] forKey:@"png"];
    NSBitmapImageRep *r = d ? [NSBitmapImageRep imageRepWithData:d] : nil;
    if (!r) { [self release]; return nil; }
    return [self initWithCGImage:[r CGImage]];
}

- (id)copyWithZone:(NSZone *)z { return [[KPCGImageRep allocWithZone:z] initWithCGImage:_image]; }
- (void)dealloc { CGImageRelease(_image); [super dealloc]; }
@end

@implementation KPCGImageView {
    NSImage *_image;
}
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)i
{
    if (i == _image) return;
    [_image release]; _image = [i retain];
    [self setNeedsDisplay:YES];
}
- (void)drawRect:(NSRect)r { [_image drawInRect:self.bounds fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1]; }
- (void)dealloc { [_image release]; [super dealloc]; }
@end

@implementation KPSlideShowButtonCell
@synthesize disabledImage;
- (void)drawImage:(NSImage *)image withFrame:(NSRect)f inView:(NSView *)v
{
    [super drawImage:(!self.isEnabled && disabledImage) ? disabledImage : image withFrame:f inView:v];
}
- (void)dealloc { [disabledImage release]; [super dealloc]; }
@end

@implementation KPFontPopUpButtonCell {
    NSImage *_fontImage;
}
- (NSImage *)image { return _fontImage; }
- (void)setImage:(NSImage *)i { [_fontImage release]; _fontImage = [i retain]; }
- (void)dealloc { [_fontImage release]; [super dealloc]; }
- (NSRect)imageRectForBounds:(NSRect)b
{
    NSSize s = self.image.size;
    return NSMakeRect(b.origin.x + 4, b.origin.y + (b.size.height - s.height) / 2, s.width, s.height);
}
- (void)drawImageWithFrame:(NSRect)f inView:(NSView *)v
{
    [self.image drawInRect:[self imageRectForBounds:f] fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
}
@end

@implementation KPMedia {
    NSURL *_url;
}
- (instancetype)initWithURL:(NSURL *)url
{
    if ((self = [super init])) [self loadFromURL:url];
    return self;
}
- (BOOL)loadFromURL:(NSURL *)url
{
    if (url != _url) { [_url release]; _url = [url copy]; }
    return [url isFileURL] ? [[NSFileManager defaultManager] fileExistsAtPath:url.path] : url != nil;
}
- (NSURL *)URL { return _url; }
+ (BOOL)supportsSecureCoding { return YES; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_url forKey:@"url"]; }
- (instancetype)initWithCoder:(NSCoder *)c { return [self initWithURL:[c decodeObjectOfClass:[NSURL class] forKey:@"url"]]; }
- (void)dealloc { [_url release]; [super dealloc]; }
@end

@implementation KPMediaProvider {
    NSMutableDictionary *_media;
}
- (instancetype)init { if ((self = [super init])) _media = [[NSMutableDictionary alloc] init]; return self; }
- (void)registerMedia:(KPMedia *)m forURL:(NSURL *)u { if (m && u) _media[u] = m; }
- (void)unregisterMediaForURL:(NSURL *)u { if (u) [_media removeObjectForKey:u]; }
- (KPMedia *)mediaForURL:(NSURL *)u { return u ? _media[u] : nil; }
- (NSDictionary *)mediaByURL { return _media; }
- (void)dealloc { [_media release]; [super dealloc]; }
@end

@implementation KPAudioDevice {
    NSString *_id;
}
- (instancetype)initWithDeviceIdentifier:(NSString *)i { if ((self = [super init])) _id = [i copy]; return self; }
- (NSString *)deviceIdentifier { return _id; }
- (void)dealloc { [_id release]; [super dealloc]; }
@end
@implementation KPAudioInputDevice @end
@implementation KPAudioOutputDevice @end

@implementation KPGenericPlayer {
    AVAudioPlayer *_player;
}
@synthesize delegate;

- (instancetype)init { return [super init]; }

- (BOOL)setFilename:(NSString *)path
{
    [_player stop]; [_player release]; _player = nil;
    NSError *e = nil;
    _player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:&e];
    _player.delegate = self;
    return _player != nil;
}

- (NSTimeInterval)duration { return _player.duration; }
- (float)volume { return _player ? _player.volume : 1; }
- (void)setVolume:(float)v { _player.volume = MAX(0, MIN(1, v)); }
- (NSTimeInterval)currentSampleTime { return _player.currentTime; }
- (void)setCurrentSampleTime:(NSTimeInterval)t { _player.currentTime = MAX(0, MIN(t, _player.duration)); }
- (BOOL)isPlaying { return _player.playing; }
- (void)start { [_player play]; }
- (void)stop { [_player stop]; }
- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)p successfully:(BOOL)ok
{
    if ([delegate respondsToSelector:@selector(playerDidFinish:)]) [delegate playerDidFinish:self];
}
- (void)dealloc { [_player stop]; [_player release]; [super dealloc]; }
@end
@implementation KPSAGenericPlayer @end

@implementation KPInputDeviceFile {
    NSString *_path;
    AVAudioRecorder *_rec;
    BOOL _paused;
}

- (instancetype)initWithFilename:(NSString *)path { if ((self = [super init])) _path = [path copy]; return self; }
- (instancetype)init { return [self initWithFilename:nil]; }
- (NSString *)filename { return _path; }
- (void)setFilename:(NSString *)p { [self invalidate]; [_path release]; _path = [p copy]; }

- (void)createEmptyFile
{
    if (_path) [[NSFileManager defaultManager] createFileAtPath:_path contents:[NSData data] attributes:nil];
}

- (BOOL)hasData
{
    NSDictionary *a = _path ? [[NSFileManager defaultManager] attributesOfItemAtPath:_path error:nil] : nil;
    return [a fileSize] > 0;
}

- (BOOL)isRunning { return _rec.recording; }
- (BOOL)isPaused { return _paused; }
- (int)channelCount { return 1; }

- (float)signalVolumeForChannel:(int)ch
{
    if (!_rec.recording) return 0;
    [_rec updateMeters];
    float db = [_rec averagePowerForChannel:0];       // -160...0
    return MAX(0, MIN(1, powf(10, db / 20)));
}

- (BOOL)start
{
    if (!_path) return NO;
    [_rec release];
    NSDictionary *s = @{AVFormatIDKey: @(kAudioFormatLinearPCM), AVSampleRateKey: @44100, AVNumberOfChannelsKey: @1, AVLinearPCMBitDepthKey: @16};
    _rec = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:_path] settings:s error:nil];
    _rec.meteringEnabled = YES;
    _paused = NO;
    return [_rec record];
}

- (void)pause { if (_rec.recording) { [_rec pause]; _paused = YES; } }
- (void)resume { if (_paused) { [_rec record]; _paused = NO; } }
- (void)stop { [_rec stop]; _paused = NO; }
- (void)invalidate { [_rec stop]; [_rec release]; _rec = nil; _paused = NO; }

- (BOOL)writeToFile:(NSString *)p atomically:(BOOL)a
{
    NSData *d = _path ? [NSData dataWithContentsOfFile:_path] : nil;
    return d && [d writeToFile:p atomically:a];
}

- (void)dealloc { [_rec stop]; [_rec release]; [_path release]; [super dealloc]; }
@end
