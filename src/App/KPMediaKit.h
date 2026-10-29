// RCGImageRep, RCGImageView, RSlideShowButtonCell, RFontPopUpButtonCell, KPMedia, KPMediaProvider, AUDevice and friends,
// GenericPlayer / SAGenericPlayer, AUInputDeviceFile (rebuilt on AppKit and AVFoundation).
#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>

// An NSImageRep over a CGImage (RCGImageRep); archives as PNG data.
@interface KPCGImageRep : NSImageRep <NSCopying, NSSecureCoding>
- (instancetype)initWithCGImage:(CGImageRef)image;
- (CGImageRef)cgImage;
@end

// A view that draws one NSImage scaled to its bounds (RCGImageView).
@interface KPCGImageView : NSView
@property(retain) NSImage *image;
@end

// Button cell that draws its disabled image when disabled (RSlideShowButtonCell).
@interface KPSlideShowButtonCell : NSButtonCell
@property(retain) NSImage *disabledImage;
@end

// Pop-up cell whose image is drawn at the left of the bounds, 4 points in (RFontPopUpButtonCell).
@interface KPFontPopUpButtonCell : NSPopUpButtonCell
@end

// KPMedia: a media file addressed by URL. KPMediaProvider: the registry of loaded media by URL.
@interface KPMedia : NSObject <NSSecureCoding>
- (instancetype)initWithURL:(NSURL *)url;
- (BOOL)loadFromURL:(NSURL *)url;               // NO when the file isn't there
- (NSURL *)URL;
@end

@interface KPMediaProvider : NSObject
- (void)registerMedia:(KPMedia *)media forURL:(NSURL *)url;
- (void)unregisterMediaForURL:(NSURL *)url;
- (KPMedia *)mediaForURL:(NSURL *)url;
- (NSDictionary *)mediaByURL;
@end

// AUDevice and its input / output kinds: just an identifier.
@interface KPAudioDevice : NSObject
- (instancetype)initWithDeviceIdentifier:(NSString *)identifier;
- (NSString *)deviceIdentifier;
@end
@interface KPAudioInputDevice : KPAudioDevice @end
@interface KPAudioOutputDevice : KPAudioDevice @end

// GenericPlayer / SAGenericPlayer: plays one sound file.
@protocol KPPlayerDelegate <NSObject>
@optional
- (void)playerDidFinish:(id)player;
@end

@interface KPGenericPlayer : NSObject <AVAudioPlayerDelegate>
@property(assign) id<KPPlayerDelegate> delegate;
@property(assign) float volume;                 // 0...1
@property(assign) NSTimeInterval currentSampleTime;
- (BOOL)setFilename:(NSString *)path;           // NO when it can't be opened
- (NSTimeInterval)duration;
- (BOOL)isPlaying;
- (void)start;
- (void)stop;
@end
@interface KPSAGenericPlayer : KPGenericPlayer @end

// AUInputDeviceFile: records the microphone into a file with a live input level.
@interface KPInputDeviceFile : NSObject
- (instancetype)initWithFilename:(NSString *)path;
- (NSString *)filename;
- (void)setFilename:(NSString *)path;
- (void)createEmptyFile;
- (BOOL)hasData;
- (BOOL)isRunning;
- (BOOL)isPaused;
- (int)channelCount;
- (float)signalVolumeForChannel:(int)channel;   // 0...1
- (BOOL)start;
- (void)pause;
- (void)resume;
- (void)stop;
- (void)invalidate;
- (BOOL)writeToFile:(NSString *)path atomically:(BOOL)atomically;
@end
