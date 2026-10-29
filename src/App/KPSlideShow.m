#import "KPSlideShow.h"
#import <ImageIO/ImageIO.h>
#include "../MHK/MHK.h"
#include "../MHK/MHKWriter.h"
#import "../MHK/MHKImage.h"
#include "../QuickDraw/QDMovie.h"
#include "../QuickDraw/QDGWorld.h"

@implementation KPSlideShow {
    NSMutableArray *_pages;     // dictionaries: @"image" (a CGImage in an NSValue pointer), @"seconds"
}

static double Clamp(double s) { return MAX(0.5, MIN(60.0, s)); }

- (instancetype)init
{
    if ((self = [super init])) _pages = [[NSMutableArray alloc] init];
    return self;
}

- (void)dealloc
{
    for (NSDictionary *p in _pages) CGImageRelease([p[@"image"] pointerValue]);
    [_pages release];
    [super dealloc];
}

- (NSUInteger)count { return [_pages count]; }

- (BOOL)insertPage:(CGImageRef)image seconds:(double)seconds atIndex:(NSUInteger)index
{
    if (!image || index > [_pages count] || [_pages count] >= 1000) return NO;
    [_pages insertObject:@{@"image": [NSValue valueWithPointer:CGImageRetain(image)], @"seconds": @(Clamp(seconds))} atIndex:index];
    return YES;
}

- (BOOL)addPage:(CGImageRef)image seconds:(double)seconds { return [self insertPage:image seconds:seconds atIndex:[_pages count]]; }

- (BOOL)removePageAtIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    CGImageRelease([_pages[index][@"image"] pointerValue]);
    [_pages removeObjectAtIndex:index];
    return YES;
}

- (BOOL)movePageFromIndex:(NSUInteger)from toIndex:(NSUInteger)to
{
    if (from >= [_pages count] || to >= [_pages count]) return NO;
    id page = [[_pages[from] retain] autorelease];
    [_pages removeObjectAtIndex:from];
    [_pages insertObject:page atIndex:to];
    return YES;
}

- (CGImageRef)pageAtIndex:(NSUInteger)index { return index < [_pages count] ? [_pages[index][@"image"] pointerValue] : NULL; }
- (double)secondsAtIndex:(NSUInteger)index { return index < [_pages count] ? [_pages[index][@"seconds"] doubleValue] : 0; }

- (BOOL)setSeconds:(double)seconds atIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    _pages[index] = @{@"image": _pages[index][@"image"], @"seconds": @(Clamp(seconds))};
    return YES;
}

- (double)totalSeconds
{
    double total = 0;
    for (NSDictionary *p in _pages) total += [p[@"seconds"] doubleValue];
    return total;
}

// The tBMP of a page: u16 width, height, bytes per row, format 0x0f05 (PNG packed), "png\0", the PNG.
static NSData *PageResource(CGImageRef image)
{
    NSMutableData *png = [NSMutableData data];
    CGImageDestinationRef dest = CGImageDestinationCreateWithData((CFMutableDataRef)png, CFSTR("public.png"), 1, NULL);
    if (!dest) return nil;
    CGImageDestinationAddImage(dest, image, NULL);
    BOOL ok = CGImageDestinationFinalize(dest);
    CFRelease(dest);
    if (!ok) return nil;
    size_t w = CGImageGetWidth(image), h = CGImageGetHeight(image);
    uint8_t head[12] = {(uint8_t)(w >> 8), (uint8_t)w, (uint8_t)(h >> 8), (uint8_t)h, (uint8_t)((w * 4) >> 8), (uint8_t)(w * 4), 0x0f, 0x05, 'p', 'n', 'g', 0};
    NSMutableData *out = [NSMutableData dataWithBytes:head length:sizeof head];
    [out appendData:png];
    return out;
}

// kSLD (private): u16 slide count, then per slide a u32 of the seconds in milliseconds.
- (BOOL)saveToPath:(NSString *)path
{
    if (!path || ![_pages count]) return NO;
    MHKWriter *w = MHKWriterNew();
    BOOL ok = w != NULL;
    NSMutableData *times = [NSMutableData dataWithLength:2 + [_pages count] * 4];
    uint8_t *t = [times mutableBytes];
    t[0] = (uint8_t)([_pages count] >> 8); t[1] = (uint8_t)[_pages count];
    for (NSUInteger i = 0; ok && i < [_pages count]; i++) {
        NSData *res = PageResource([_pages[i][@"image"] pointerValue]);
        ok = res && MHKWriterAdd(w, MHK_TYPE('t', 'B', 'M', 'P'), (uint16_t)(i + 1), [res bytes], [res length]) == 0;
        uint32_t ms = (uint32_t)([_pages[i][@"seconds"] doubleValue] * 1000 + 0.5);
        t[2 + i * 4] = (uint8_t)(ms >> 24); t[3 + i * 4] = (uint8_t)(ms >> 16); t[4 + i * 4] = (uint8_t)(ms >> 8); t[5 + i * 4] = (uint8_t)ms;
    }
    ok = ok && MHKWriterAdd(w, MHK_TYPE('k', 'S', 'L', 'D'), 1, [times bytes], [times length]) == 0 && MHKWriterSave(w, [path fileSystemRepresentation]) == 0;
    MHKWriterFree(w);
    return ok;
}

+ (KPSlideShow *)slideShowAtPath:(NSString *)path
{
    MHKArchive *a = path ? MHKArchiveOpen([path fileSystemRepresentation]) : NULL;
    if (!a) return nil;
    size_t n = 0;
    const uint8_t *t = MHKArchiveResourceData(a, MHK_TYPE('k', 'S', 'L', 'D'), 1, &n);
    KPSlideShow *show = nil;
    if (t && n >= 2) {
        NSUInteger count = (NSUInteger)(t[0] << 8 | t[1]);
        show = [[[KPSlideShow alloc] init] autorelease];
        for (NSUInteger i = 0; i < count && n >= 2 + (i + 1) * 4; i++) {
            size_t len = 0;
            const uint8_t *page = MHKArchiveResourceData(a, MHK_TYPE('t', 'B', 'M', 'P'), (uint16_t)(i + 1), &len);
            CGImageRef image = page ? MHKImageCreate(page, len, NULL) : NULL;
            double seconds = ((uint32_t)t[2 + i * 4] << 24 | (uint32_t)t[3 + i * 4] << 16 | (uint32_t)t[4 + i * 4] << 8 | t[5 + i * 4]) / 1000.0;
            if (!image || ![show addPage:image seconds:seconds]) { CGImageRelease(image); show = nil; break; }
            CGImageRelease(image);
        }
        if (show && ![show count]) show = nil;
    }
    MHKArchiveClose(a);
    return show;
}

- (BOOL)exportMovieToPath:(NSString *)path reduced:(BOOL)reduced
{
    if (!path || ![_pages count]) return NO;
    CGImageRef first = [self pageAtIndex:0];
    int w = (int)(reduced ? CGImageGetWidth(first) / 2 : CGImageGetWidth(first)) & ~1, h = (int)(reduced ? CGImageGetHeight(first) / 2 : CGImageGetHeight(first)) & ~1;
    if (w < 2 || h < 2) return NO;
    QDRect bounds;
    QDSetRect(&bounds, 0, 0, (int16_t)w, (int16_t)h);
    QDGWorld *world = QDNewGWorld(&bounds);
    QDMovieWriter *writer = world ? QDMovieWriterNew([path fileSystemRepresentation], w, h) : NULL;
    BOOL ok = writer != NULL;
    for (NSUInteger i = 0; ok && i < [_pages count]; i++) {
        CGImageRef image = [_pages[i][@"image"] pointerValue];
        QDPixMap *pm = QDGetGWorldPixMap(world);
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef cx = CGBitmapContextCreate(pm->pixels, (size_t)w, (size_t)h, 8, (size_t)pm->rowWords * 4, space, kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
        CGColorSpaceRelease(space);
        if (cx) {   // white, then the page fitted inside and centred
            CGContextSetRGBFillColor(cx, 1, 1, 1, 1);
            CGContextFillRect(cx, CGRectMake(0, 0, w, h));
            double iw = (double)CGImageGetWidth(image), ih = (double)CGImageGetHeight(image), scale = MIN(w / iw, h / ih);
            CGContextSetInterpolationQuality(cx, kCGInterpolationHigh);
            CGContextDrawImage(cx, CGRectMake((w - iw * scale) / 2, (h - ih * scale) / 2, iw * scale, ih * scale), image);
            CGContextRelease(cx);
        }
        ok = cx != NULL && QDMovieWriterAddFrame(writer, world, (int32_t)([_pages[i][@"seconds"] doubleValue] * 600 + 0.5)) == QDMovieNoErr;
    }
    if (writer) ok = (QDMovieWriterFinish(writer) == QDMovieNoErr) && ok;
    if (world) QDDisposeGWorld(world);
    if (!ok) [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    return ok;
}

@end
