#import <Cocoa/Cocoa.h>
#import "../src/App/KPMediaKit.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

@interface Done : NSObject <KPPlayerDelegate> @end
@implementation Done @end

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        // image rep
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        CGContextRef g = CGBitmapContextCreate(NULL, 8, 4, 8, 0, cs, kCGImageAlphaPremultipliedLast);
        CGContextSetRGBFillColor(g, 1, 0, 0, 1); CGContextFillRect(g, CGRectMake(0, 0, 8, 4));
        CGImageRef img = CGBitmapContextCreateImage(g);
        KPCGImageRep *r = [[KPCGImageRep alloc] initWithCGImage:img];
        CHECK(r.pixelsWide == 8 && r.pixelsHigh == 4 && r.bitsPerSample == 8 && r.hasAlpha, "rep properties");
        CHECK(NSEqualSizes(r.size, NSMakeSize(8, 4)) && [r cgImage] == img, "rep size and image");
        NSData *arch = [NSKeyedArchiver archivedDataWithRootObject:r requiringSecureCoding:YES error:nil];
        KPCGImageRep *r2 = [NSKeyedUnarchiver unarchivedObjectOfClass:[KPCGImageRep class] fromData:arch error:nil];
        CHECK(r2 && r2.pixelsWide == 8, "rep survives archiving");
        KPCGImageRep *r3 = [r copy];
        CHECK([r3 cgImage] == img, "copy shares the image");

        KPCGImageView *v = [[KPCGImageView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
        NSImage *ni = [[NSImage alloc] initWithSize:NSMakeSize(4, 4)];
        v.image = ni;
        CHECK(v.image == ni, "image view image");

        KPSlideShowButtonCell *cell = [[KPSlideShowButtonCell alloc] init];
        cell.disabledImage = ni;
        CHECK(cell.disabledImage == ni, "button cell disabled image");
        KPFontPopUpButtonCell *pc = [[KPFontPopUpButtonCell alloc] init];
        pc.image = [[NSImage alloc] initWithSize:NSMakeSize(10, 8)];
        NSRect ir = [pc imageRectForBounds:NSMakeRect(0, 0, 100, 20)];
        CHECK(NSEqualRects(ir, NSMakeRect(4, 6, 10, 8)), "font pop-up image rect");

        // media registry
        NSURL *u = [NSURL fileURLWithPath:@"/etc/hosts"];
        KPMedia *m = [[KPMedia alloc] initWithURL:u];
        CHECK([m loadFromURL:u] && ![m loadFromURL:[NSURL fileURLWithPath:@"/no/such/file"]], "media load");
        KPMediaProvider *mp = [[KPMediaProvider alloc] init];
        [mp registerMedia:m forURL:u];
        CHECK([mp mediaForURL:u] == m && [[mp mediaByURL] count] == 1, "register");
        [mp unregisterMediaForURL:u];
        CHECK(![mp mediaForURL:u], "unregister");
        NSData *ma = [NSKeyedArchiver archivedDataWithRootObject:m requiringSecureCoding:YES error:nil];
        KPMedia *m2 = [NSKeyedUnarchiver unarchivedObjectOfClass:[KPMedia class] fromData:ma error:nil];
        CHECK([[m2 URL] isEqual:[m URL]], "media archive");

        CHECK([[[[KPAudioInputDevice alloc] initWithDeviceIdentifier:@"mic"] deviceIdentifier] isEqual:@"mic"], "device id");

        // players: a one-second WAV written here
        NSString *wav = [NSTemporaryDirectory() stringByAppendingPathComponent:@"kpmediakit.wav"];
        uint32_t n = 8000, rate = 8000;
        NSMutableData *d = [NSMutableData data];
        uint32_t v32; uint16_t v16;
        [d appendBytes:"RIFF" length:4]; v32 = 36 + n * 2; [d appendBytes:&v32 length:4]; [d appendBytes:"WAVEfmt " length:8];
        v32 = 16; [d appendBytes:&v32 length:4]; v16 = 1; [d appendBytes:&v16 length:2]; [d appendBytes:&v16 length:2];
        v32 = rate; [d appendBytes:&v32 length:4]; v32 = rate * 2; [d appendBytes:&v32 length:4];
        v16 = 2; [d appendBytes:&v16 length:2]; v16 = 16; [d appendBytes:&v16 length:2];
        [d appendBytes:"data" length:4]; v32 = n * 2; [d appendBytes:&v32 length:4];
        [d appendData:[NSMutableData dataWithLength:n * 2]];
        [d writeToFile:wav atomically:YES];
        KPGenericPlayer *p = [[KPSAGenericPlayer alloc] init];
        CHECK(![p setFilename:@"/no/such.wav"], "missing file refused");
        CHECK([p setFilename:wav] && fabs([p duration] - 1.0) < 0.01, "duration of the wav");
        p.volume = 2; CHECK(p.volume == 1, "volume clamps");
        p.currentSampleTime = 5; CHECK(fabs(p.currentSampleTime - 1.0) < 0.01, "seek clamps to the end");
        CHECK(![p isPlaying], "not playing yet");

        KPInputDeviceFile *f = [[KPInputDeviceFile alloc] initWithFilename:[NSTemporaryDirectory() stringByAppendingPathComponent:@"kpmic.caf"]];
        [f createEmptyFile];
        CHECK(![f hasData] && ![f isRunning] && [f channelCount] == 1 && [f signalVolumeForChannel:0] == 0, "input file idle");
        [f invalidate];
        [[NSFileManager defaultManager] removeItemAtPath:wav error:nil];
        [[NSFileManager defaultManager] removeItemAtPath:[f filename] error:nil];
    }
    puts(fails ? "kpmediakit FAILED" : "kpmediakit: all passed");
    return fails != 0;
}
