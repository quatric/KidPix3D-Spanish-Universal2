#import <AVFoundation/AVFoundation.h>
#import <CoreVideo/CoreVideo.h>
#include <stdio.h>
#include <stdlib.h>
#include "../src/QuickDraw/QDMovie.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

// Writes a one second, 10 frame, 64 x 48 H.264 movie fading from red to blue.
static BOOL makeMovie(NSString *path)
{
    NSURL *url = [NSURL fileURLWithPath:path];
    [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
    NSError *error = nil;
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:url fileType:AVFileTypeQuickTimeMovie error:&error];
    if (!writer) return NO;
    NSDictionary *settings = @{AVVideoCodecKey: AVVideoCodecTypeH264, AVVideoWidthKey: @64, AVVideoHeightKey: @48};
    AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:settings];
    NSDictionary *attrs = @{(id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA), (id)kCVPixelBufferWidthKey: @64, (id)kCVPixelBufferHeightKey: @48};
    AVAssetWriterInputPixelBufferAdaptor *adaptor = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input sourcePixelBufferAttributes:attrs];
    [writer addInput:input];
    if (![writer startWriting]) return NO;
    [writer startSessionAtSourceTime:kCMTimeZero];
    for (int i = 0; i < 10; i++) {
        while (!input.readyForMoreMediaData) [NSThread sleepForTimeInterval:0.01];
        CVPixelBufferRef buffer = NULL;
        CVPixelBufferCreate(NULL, 64, 48, kCVPixelFormatType_32BGRA, (CFDictionaryRef)attrs, &buffer);
        CVPixelBufferLockBaseAddress(buffer, 0);
        uint8_t *base = CVPixelBufferGetBaseAddress(buffer);
        size_t stride = CVPixelBufferGetBytesPerRow(buffer);
        for (int y = 0; y < 48; y++)
            for (int x = 0; x < 64; x++) {
                uint8_t *p = base + y * stride + x * 4;   // BGRA
                p[0] = (uint8_t)(i * 255 / 9); p[1] = 0; p[2] = (uint8_t)(255 - i * 255 / 9); p[3] = 255;
            }
        CVPixelBufferUnlockBaseAddress(buffer, 0);
        [adaptor appendPixelBuffer:buffer withPresentationTime:CMTimeMake(i, 10)];
        CVPixelBufferRelease(buffer);
    }
    [input markAsFinished];
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    [writer finishWritingWithCompletionHandler:^{ dispatch_semaphore_signal(done); }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    return writer.status == AVAssetWriterStatusCompleted;
}

static double fakeNow;
static double fakeClock(void) { return fakeNow; }
static uint32_t at(QDGWorld *w, int h, int v) { return *QDPixelAddr(QDGetGWorldPixMap(w), (int16_t)h, (int16_t)v) & 0xffffff; }

int main(void)
{
    @autoreleasepool {
        const char *tmp = getenv("TMPDIR");
        NSString *dir = [NSString stringWithFormat:@"%s/qdmovie%d", tmp && *tmp ? tmp : "/tmp", getpid()];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *path = [dir stringByAppendingPathComponent:@"red_to_blue.mov"];
        CHECK(makeMovie(path));
        CHECK(QDMovieOpenFile("/nonexistent.mov") == NULL && QDMovieOpenFile(NULL) == NULL);
        NSString *junk = [dir stringByAppendingPathComponent:@"junk.mov"];
        [@"not a movie" writeToFile:junk atomically:YES encoding:NSUTF8StringEncoding error:nil];
        CHECK(QDMovieOpenFile([junk fileSystemRepresentation]) == NULL);
        QDMovie *m = QDMovieOpenFile([path fileSystemRepresentation]);
        CHECK(m != NULL);
        if (m) {
            CHECK(QDMovieGetTimeScale(m) == 600 && QDMovieGetDuration(m) >= 570 && QDMovieGetDuration(m) <= 630);   // about a second
            QDRect nat; CHECK(QDMovieGetNaturalBounds(m, &nat) == QDMovieNoErr && nat.left == 0 && nat.top == 0 && nat.right == 64 && nat.bottom == 48);
            CHECK(QDMovieTrackCount(m, QD_FOURCC('v', 'i', 'd', 'e')) == 1 && QDMovieTrackCount(m, QD_FOURCC('s', 'o', 'u', 'n')) == 0 && QDMovieTrackCount(m, QD_FOURCC('t', 'e', 'x', 't')) == 0);
            QDGWorld *w = QDNewGWorld(&nat);
            CHECK(QDMovieTask(m) == QDMovieParamErr);                      // no GWorld yet
            QDMovieSetGWorld(m, w);
            // the first frame is red, the last blue (H.264 is lossy: the channels are close, not exact)
            CHECK(QDMovieSetTime(m, 0) == QDMovieNoErr && QDMovieTask(m) == QDMovieNoErr);
            uint32_t p = at(w, 32, 24);
            CHECK(((p >> 16) & 0xff) > 0xd0 && (p & 0xff) < 0x30);
            CHECK(QDMovieSetTime(m, 99999) == QDMovieNoErr && QDMovieGetTime(m) == QDMovieGetDuration(m) && QDMovieTask(m) == QDMovieNoErr);   // clamped to the end
            p = at(w, 32, 24);
            CHECK(((p >> 16) & 0xff) < 0x30 && (p & 0xff) > 0xd0);
            CHECK(QDMovieSetTime(m, -5) == QDMovieNoErr && QDMovieGetTime(m) == 0);
            // the box: the frame drawn at half size in the corner of a bigger world over grey
            QDRect big, box; QDSetRect(&big, 0, 0, 128, 96); QDSetRect(&box, 64, 48, 96, 72);
            QDGWorld *w2 = QDNewGWorld(&big);
            QDRect all = big;
            QDFillPixRect(QDGetGWorldPixMap(w2), &all, 0xff808080);
            QDMovieSetGWorld(m, w2);
            CHECK(QDMovieSetBox(m, &box) == QDMovieNoErr);
            QDMovieTask(m);
            p = at(w2, 80, 60);
            CHECK(((p >> 16) & 0xff) > 0xd0 && at(w2, 10, 10) == 0x808080 && at(w2, 100, 90) == 0x808080);
            QDRect empty; QDSetRect(&empty, 3, 3, 3, 9);
            CHECK(QDMovieSetBox(m, &empty) == QDMovieParamErr);
            // playing, on a fake clock: the time follows the clock times the rate, stops at the end, loops, runs backwards
            QDMovieSetClock(fakeClock);
            QDMovieSetBox(m, &nat); QDMovieSetGWorld(m, w);
            int32_t d = QDMovieGetDuration(m);
            fakeNow = 100.0;
            QDMovieGoToBeginning(m);
            CHECK(QDMovieGetRate(m) == 0 && !QDMovieIsDone(m));
            fakeNow = 101.0; QDMovieTask(m); CHECK(QDMovieGetTime(m) == 0);    // stopped: the clock does not move it
            CHECK(QDMovieStart(m) == QDMovieNoErr && QDMovieGetRate(m) == QDMovieRateNormal);
            fakeNow = 101.25; CHECK(QDMovieTask(m) == QDMovieNoErr && labs(QDMovieGetTime(m) - 150) <= 1);
            p = at(w, 32, 24); CHECK(((p >> 16) & 0xff) > 0x50 && (p & 0xff) < 0xb0 && ((p >> 16) & 0xff) < 0xff - 0x20);   // a quarter of the way: mostly red
            QDMovieStop(m); fakeNow = 105.0; QDMovieTask(m); CHECK(labs(QDMovieGetTime(m) - 150) <= 1);
            QDMovieSetRate(m, 2 * QDMovieRateNormal);                          // double speed
            fakeNow = 105.25; QDMovieTask(m); CHECK(labs(QDMovieGetTime(m) - 450) <= 1);
            QDMovieSetRate(m, -QDMovieRateNormal);                             // backwards
            fakeNow = 105.5; QDMovieTask(m); CHECK(labs(QDMovieGetTime(m) - 300) <= 1);
            fakeNow = 109.0; QDMovieTask(m); CHECK(QDMovieGetTime(m) == 0 && QDMovieGetRate(m) == 0);   // stops at the start
            QDMovieStart(m); fakeNow = 120.0; QDMovieTask(m);
            CHECK(QDMovieGetTime(m) == d && QDMovieGetRate(m) == 0 && QDMovieIsDone(m));   // stops at the end and is done
            QDMovieGoToBeginning(m); CHECK(!QDMovieIsDone(m));
            QDMovieSetLooping(m, 1); QDMovieStart(m);
            fakeNow = 120.0 + (double)d / 600 * 2.5; QDMovieTask(m);          // two and a half runs: halfway round
            CHECK(QDMovieGetRate(m) == QDMovieRateNormal && labs(QDMovieGetTime(m) - d / 2) <= 2 && !QDMovieIsDone(m));
            QDMovieSetClock(NULL);
            QDDisposeGWorld(w); QDDisposeGWorld(w2);
            QDMovieDispose(m);
        }
        [[NSFileManager defaultManager] removeItemAtPath:dir error:nil];
        if (!fails) printf("qdmovie_test: ok\n");
    }
    return fails;
}
