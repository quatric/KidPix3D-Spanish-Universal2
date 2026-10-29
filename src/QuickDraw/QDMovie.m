// QuickTime's movie calls are synchronous, so this uses AVFoundation's synchronous track and asset calls (deprecated in macOS 15 for the
// asynchronous loading ones) on purpose.
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#import <AVFoundation/AVFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <math.h>
#include "QDMovie.h"

static double (*clockFunction)(void);
static double now(void) { return clockFunction ? clockFunction() : CFAbsoluteTimeGetCurrent(); }
void QDMovieSetClock(double (*clock)(void)) { clockFunction = clock; }

struct QDMovie {
    AVURLAsset *asset;
    AVAssetImageGenerator *generator;
    int32_t duration;
    int32_t time;
    double exactTime;      // the time with its fraction, in time scale units
    int32_t rate;
    int looping;
    double lastClock;
    QDRect natural, box;
    QDGWorld *world;
};

QDMovie *QDMovieOpenFile(const char *path)
{
    if (!path) return NULL;
    @autoreleasepool {
        NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path]];
        AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
        if (![asset isReadable]) return NULL;
        NSArray<AVAssetTrack *> *video = [asset tracksWithMediaType:AVMediaTypeVideo];
        NSArray<AVAssetTrack *> *audio = [asset tracksWithMediaType:AVMediaTypeAudio];
        if (![video count] && ![audio count]) return NULL;
        QDMovie *m = calloc(1, sizeof *m);
        m->asset = [asset retain];
        double seconds = CMTimeGetSeconds([asset duration]);
        m->duration = (int32_t)(seconds * QDMovieTimeScale + 0.5);
        if ([video count]) {
            CGSize size = [video[0] naturalSize];
            QDSetRect(&m->natural, 0, 0, (int16_t)(size.width + 0.5), (int16_t)(size.height + 0.5));
            m->generator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
            m->generator.appliesPreferredTrackTransform = YES;
            m->generator.requestedTimeToleranceBefore = kCMTimeZero;
            m->generator.requestedTimeToleranceAfter = kCMTimeZero;
        }
        m->box = m->natural;
        return m;
    }
}

void QDMovieDispose(QDMovie *m)
{
    if (!m) return;
    [m->generator release];
    [m->asset release];
    free(m);
}

int32_t QDMovieGetTimeScale(const QDMovie *m) { return m ? QDMovieTimeScale : 0; }
int32_t QDMovieGetDuration(const QDMovie *m) { return m ? m->duration : 0; }

int QDMovieGetNaturalBounds(const QDMovie *m, QDRect *bounds)
{
    if (!m || !bounds) return QDMovieParamErr;
    *bounds = m->natural;
    return QDMovieNoErr;
}

int QDMovieTrackCount(const QDMovie *m, uint32_t mediaType)
{
    if (!m) return 0;
    NSString *type = mediaType == QD_FOURCC('v', 'i', 'd', 'e') ? AVMediaTypeVideo : mediaType == QD_FOURCC('s', 'o', 'u', 'n') ? AVMediaTypeAudio : nil;
    return type ? (int)[[m->asset tracksWithMediaType:type] count] : 0;
}

int QDMovieSetBox(QDMovie *m, const QDRect *box)
{
    if (!m || !box || box->right <= box->left || box->bottom <= box->top) return QDMovieParamErr;
    m->box = *box;
    return QDMovieNoErr;
}

int QDMovieSetGWorld(QDMovie *m, QDGWorld *world)
{
    if (!m) return QDMovieParamErr;
    m->world = world;
    return QDMovieNoErr;
}

int QDMovieSetTime(QDMovie *m, int32_t t)
{
    if (!m) return QDMovieParamErr;
    m->time = t < 0 ? 0 : t > m->duration ? m->duration : t;
    m->exactTime = m->time;
    return QDMovieNoErr;
}

int QDMovieSetRate(QDMovie *m, int32_t rate)
{
    if (!m) return QDMovieParamErr;
    m->rate = rate;
    m->lastClock = now();
    return QDMovieNoErr;
}

int QDMovieStart(QDMovie *m) { return QDMovieSetRate(m, QDMovieRateNormal); }
int QDMovieStop(QDMovie *m) { return QDMovieSetRate(m, 0); }
int32_t QDMovieGetRate(const QDMovie *m) { return m ? m->rate : 0; }
int QDMovieGoToBeginning(QDMovie *m) { return QDMovieSetTime(m, 0); }
int QDMovieSetLooping(QDMovie *m, int looping) { if (!m) return QDMovieParamErr; m->looping = looping != 0; return QDMovieNoErr; }
int QDMovieIsDone(const QDMovie *m) { return m && !m->looping && m->duration > 0 && m->time >= m->duration; }

// MoviesTask's clock step: time moves by elapsed seconds * rate; at the end it stops (or wraps when looping), at the start of a backwards
// run it stops at 0.
static void advance(QDMovie *m)
{
    double t = now();
    double elapsed = t - m->lastClock;
    m->lastClock = t;
    if (m->rate == 0 || elapsed <= 0 || m->duration <= 0) return;
    double exact = m->exactTime + elapsed * ((double)m->rate / QDMovieRateNormal) * QDMovieTimeScale;
    if (exact >= m->duration) {
        if (m->looping) { exact = fmod(exact, m->duration); }
        else if (m->rate > 0) { exact = m->duration; m->rate = 0; }
    } else if (exact <= 0) {
        if (m->looping) { exact = m->duration + fmod(exact, m->duration); }
        else { exact = 0; m->rate = 0; }
    }
    m->exactTime = exact;
    m->time = (int32_t)(exact + 0.5);
    if (m->time > m->duration) m->time = m->duration;
}

int32_t QDMovieGetTime(const QDMovie *m) { return m ? m->time : 0; }

int QDMovieTask(QDMovie *m)
{
    if (!m) return QDMovieParamErr;
    advance(m);   // the time moves even with nowhere to draw
    if (!m->world) return QDMovieParamErr;
    if (!m->generator) return QDMovieNoErr;   // audio only: nothing to draw
    @autoreleasepool {
        CMTime when = CMTimeMake(m->time, QDMovieTimeScale);
        // the last instant has no frame of its own: ask for one tick before the end
        if (m->time >= m->duration && m->duration > 0) when = CMTimeMake(m->duration - 1, QDMovieTimeScale);
        NSError *error = nil;
        CGImageRef image = [m->generator copyCGImageAtTime:when actualTime:NULL error:&error];
        if (!image) return QDMovieIOErr;
        QDPixMap *pm = QDGetGWorldPixMap(m->world);
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        int w = pm->bounds.right - pm->bounds.left, h = pm->bounds.bottom - pm->bounds.top;
        CGContextRef c = CGBitmapContextCreate(pm->pixels, (size_t)w, (size_t)h, 8, pm->rowWords * 4, space, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
        CGColorSpaceRelease(space);
        if (c) {
            CGRect r = CGRectMake(m->box.left - pm->bounds.left, h - (m->box.bottom - pm->bounds.top), m->box.right - m->box.left, m->box.bottom - m->box.top);
            CGContextSetInterpolationQuality(c, kCGInterpolationHigh);
            CGContextDrawImage(c, r, image);
            CGContextRelease(c);
        }
        CGImageRelease(image);
        return c ? QDMovieNoErr : QDMovieIOErr;
    }
}
