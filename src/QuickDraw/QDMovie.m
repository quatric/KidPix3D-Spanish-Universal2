// QuickTime's movie calls are synchronous, so this uses AVFoundation's synchronous track and asset calls (deprecated in macOS 15 for the
// asynchronous loading ones) on purpose.
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#import <AVFoundation/AVFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include "QDMovie.h"

struct QDMovie {
    AVURLAsset *asset;
    AVAssetImageGenerator *generator;
    int32_t duration;
    int32_t time;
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
    return QDMovieNoErr;
}

int32_t QDMovieGetTime(const QDMovie *m) { return m ? m->time : 0; }

int QDMovieTask(QDMovie *m)
{
    if (!m || !m->world) return QDMovieParamErr;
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
