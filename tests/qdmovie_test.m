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
            // tracks and media: one video track in a movie with no sound
            CHECK(QDMovieTrackTotal(m) == 1 && QDMovieIndTrack(m, 0) == NULL && QDMovieIndTrack(m, 2) == NULL);
            QDTrack *vt = QDMovieIndTrack(m, 1);
            CHECK(vt && QDTrackMediaType(vt) == QD_FOURCC('v', 'i', 'd', 'e') && QDMovieTrackByID(m, QDTrackID(vt)) == vt && QDMovieTrackByID(m, 9999) == NULL);
            CHECK(labs(QDTrackDuration(vt) - QDMovieGetDuration(m)) <= 60 && QDMediaTimeScale(vt) > 0 && QDMediaDuration(vt) > 0);
            double tw = 0, th = 0; CHECK(QDTrackDimensions(vt, &tw, &th) == QDMovieNoErr && tw == 64 && th == 48);
            // samples: ten compressed frames, a tenth of a second each
            int32_t frames = QDMediaSampleCount(vt);
            CHECK(frames == 10);
            const uint8_t *sd = NULL; size_t sz = 0; int32_t st = -1, du = -1, prev = -1;
            CHECK(QDMediaGetSample(vt, 1, &sd, &sz, &st, &du) == QDMovieNoErr && sd && sz > 0 && st == 0 && labs(du - QDMediaTimeScale(vt) / 10) <= QDMediaTimeScale(vt) / 100);
            int ordered = 1;
            for (int32_t i = 1; i <= frames; i++) { QDMediaGetSample(vt, i, NULL, NULL, &st, NULL); if (st < prev) ordered = 0; prev = st; }
            CHECK(ordered && QDMediaGetSample(vt, 0, &sd, &sz, &st, &du) == QDMovieParamErr && QDMediaGetSample(vt, frames + 1, &sd, &sz, &st, &du) == QDMovieParamErr);
            int32_t scaleV = QDMediaTimeScale(vt);
            CHECK(QDMediaTimeToSampleNum(vt, 0) == 1 && QDMediaTimeToSampleNum(vt, scaleV * 55 / 100) == 6 && QDMediaTimeToSampleNum(vt, scaleV * 5) == 0);
            CHECK(QDMediaSampleCount(NULL) == 0 && QDMediaGetSample(NULL, 1, NULL, NULL, NULL, NULL) == QDMovieParamErr && QDMediaTimeToSampleNum(NULL, 0) == 0);
            QDSampleDescription sdv;
            CHECK(QDMediaGetSampleDescription(vt, &sdv) == QDMovieNoErr && sdv.format == QD_FOURCC('a', 'v', 'c', '1') && sdv.width == 64 && sdv.height == 48 && sdv.sampleRate == 0 && sdv.channels == 0);
            CHECK(QDMediaGetSampleDescription(NULL, &sdv) == QDMovieParamErr && QDMediaGetSampleDescription(vt, NULL) == QDMovieParamErr);
            // a disabled video track draws nothing, enabled again it does
            QDMovieSetBox(m, &nat); QDMovieSetGWorld(m, w);                    // back to the whole of the first world
            QDRect allw; QDSetRect(&allw, 0, 0, 64, 48);
            QDFillPixRect(QDGetGWorldPixMap(w), &allw, 0xff808080);
            QDMovieSetTime(m, 0);
            CHECK(QDTrackGetEnabled(vt) == 1 && QDTrackSetEnabled(vt, 0) == QDMovieNoErr && QDTrackGetEnabled(vt) == 0);
            QDMovieTask(m); CHECK(at(w, 32, 24) == 0x808080);
            QDTrackSetEnabled(vt, 1); QDMovieTask(m); p = at(w, 32, 24); CHECK(((p >> 16) & 0xff) > 0xd0);
            CHECK(QDTrackID(NULL) == 0 && QDTrackMediaType(NULL) == 0 && QDTrackDimensions(NULL, &tw, &th) == QDMovieParamErr && QDMovieTrackTotal(NULL) == 0);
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
        // making a movie: five 64 x 48 frames of different colours, a tenth of a second each, read back through the player half
        {
            NSString *made = [dir stringByAppendingPathComponent:@"made.mov"];
            QDRect fb; QDSetRect(&fb, 0, 0, 64, 48);
            QDGWorld *fw = QDNewGWorld(&fb);
            CHECK(QDMovieWriterNew("/nonexistent/folder/x.mov", 64, 48) == NULL && QDMovieWriterNew([made fileSystemRepresentation], 1, 48) == NULL && QDMovieWriterNew(NULL, 64, 48) == NULL);
            QDMovieWriter *mw = QDMovieWriterNew([made fileSystemRepresentation], 64, 48);
            CHECK(mw != NULL);
            if (mw) {
                static const uint32_t colours[5] = {0xffff0000, 0xff00ff00, 0xff0000ff, 0xffffff00, 0xffffffff};
                CHECK(QDMovieWriterAddFrame(mw, fw, 0) == QDMovieParamErr && QDMovieWriterAddFrame(mw, NULL, 60) == QDMovieParamErr);
                for (int i = 0; i < 5; i++) {
                    QDFillPixRect(QDGetGWorldPixMap(fw), &fb, colours[i]);
                    CHECK(QDMovieWriterAddFrame(mw, fw, 60) == QDMovieNoErr);
                }
                CHECK(QDMovieWriterDuration(mw) == 300);
                QDRect small; QDSetRect(&small, 0, 0, 10, 10);
                QDGWorld *tiny = QDNewGWorld(&small);
                CHECK(QDMovieWriterAddFrame(mw, tiny, 60) == QDMovieParamErr);       // too small for the movie
                QDDisposeGWorld(tiny);
                CHECK(QDMovieWriterFinish(mw) == QDMovieNoErr);
                QDMovie *rm = QDMovieOpenFile([made fileSystemRepresentation]);
                CHECK(rm != NULL);
                if (rm) {
                    CHECK(labs(QDMovieGetDuration(rm) - 300) <= 30 && QDMovieTrackTotal(rm) == 1);
                    QDGWorld *rw = QDNewGWorld(&fb);
                    QDMovieSetGWorld(rm, rw);
                    for (int i = 0; i < 5; i++) {
                        QDMovieSetTime(rm, i * 60 + 30);                            // the middle of each frame
                        QDMovieTask(rm);
                        uint32_t px = at(rw, 32, 24);
                        uint32_t want = colours[i] & 0xffffff;
                        int dr = abs((int)((px >> 16) & 0xff) - (int)((want >> 16) & 0xff)), dg = abs((int)((px >> 8) & 0xff) - (int)((want >> 8) & 0xff)), db = abs((int)(px & 0xff) - (int)(want & 0xff));
                        CHECK(dr < 0x50 && dg < 0x50 && db < 0x50);   // pure primaries drift in H.264 with 4:2:0 chroma (green came back as 44fb00)
                    }
                    QDDisposeGWorld(rw);
                    QDMovieDispose(rm);
                }
            }
            CHECK(QDMovieWriterFinish(NULL) == QDMovieParamErr);
            // a writer with no frames makes no movie
            QDMovieWriter *empty = QDMovieWriterNew([[dir stringByAppendingPathComponent:@"empty.mov"] fileSystemRepresentation], 64, 48);
            CHECK(empty && QDMovieWriterFinish(empty) == QDMovieNoMovie);
            QDDisposeGWorld(fw);
        }
        // an audio-only movie: a one second 440 Hz tone, AAC in an m4a. It has no video to draw, and its sound follows the movie.
        NSString *tone = [dir stringByAppendingPathComponent:@"tone.m4a"];
        {
            AVAudioFormat *pcm = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:44100 channels:1];
            AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:pcm frameCapacity:44100];
            buffer.frameLength = 44100;
            for (int i = 0; i < 44100; i++) buffer.floatChannelData[0][i] = 0.3f * sinf(2 * (float)M_PI * 440 * i / 44100);
            NSDictionary *aac = @{AVFormatIDKey: @(kAudioFormatMPEG4AAC), AVSampleRateKey: @44100, AVNumberOfChannelsKey: @1};
            NSError *error = nil;
            AVAudioFile *file = [[AVAudioFile alloc] initForWriting:[NSURL fileURLWithPath:tone] settings:aac commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:&error];
            CHECK(file && [file writeFromBuffer:buffer error:&error]);
            [file release]; [buffer release]; [pcm release];   // closes the file
        }
        QDMovie *a = QDMovieOpenFile([tone fileSystemRepresentation]);
        CHECK(a != NULL);
        if (a) {
            QDRect none; QDMovieGetNaturalBounds(a, &none);
            CHECK(QDMovieTrackCount(a, QD_FOURCC('s', 'o', 'u', 'n')) == 1 && QDMovieTrackCount(a, QD_FOURCC('v', 'i', 'd', 'e')) == 0 && none.right == 0 && none.bottom == 0);
            CHECK(QDMovieGetDuration(a) >= 570 && QDMovieGetDuration(a) <= 640 && QDMovieTask(a) == QDMovieNoErr);   // nothing to draw, no GWorld needed
            CHECK(QDMovieGetVolume(a) == QDMovieVolumeFull && QDMovieSetVolume(a, 0) == QDMovieNoErr && QDMovieGetVolume(a) == 0);
            QDMovieSetVolume(a, 0x0300); CHECK(QDMovieGetVolume(a) == 0x0300);   // kept as given, played at full
            QDMovieSetVolume(a, 0);                                              // silent for the rest of the test
            QDMovieSetClock(fakeClock);
            fakeNow = 200.0;
            CHECK(QDMovieTrackTotal(a) == 1);
            QDTrack *at0 = QDMovieIndTrack(a, 1);
            double nw = 0, nh = 0;
            CHECK(at0 && QDTrackMediaType(at0) == QD_FOURCC('s', 'o', 'u', 'n') && QDMediaTimeScale(at0) == 44100 && QDTrackDimensions(at0, &nw, &nh) == QDMovieParamErr);
            CHECK(labs(QDTrackDuration(at0) - QDMovieGetDuration(a)) <= 30 && labs(QDMediaDuration(at0) - 44100) < 2500);
            QDSampleDescription sda;
            CHECK(QDMediaGetSampleDescription(at0, &sda) == QDMovieNoErr && sda.format == QD_FOURCC('a', 'a', 'c', ' ') && sda.sampleRate == 44100 && sda.channels == 1 && sda.width == 0);
            int32_t packets = QDMediaSampleCount(at0);
            CHECK(packets >= 30 && packets <= 60);                             // AAC packets of 1024 frames: about 43 for a second
            int32_t pt = -1, pd = -1; size_t ps = 0;
            CHECK(QDMediaGetSample(at0, 2, NULL, &ps, &pt, &pd) == QDMovieNoErr && ps > 0 && pd > 0 && pt > 0 && QDMediaTimeToSampleNum(at0, pt + 1) == 2);
            CHECK(QDTrackSetEnabled(at0, 0) == QDMovieNoErr && QDTrackSetEnabled(at0, 1) == QDMovieNoErr && QDTrackGetEnabled(at0) == 1);
            CHECK(QDMovieAudioRate(a) == 0 && QDMovieAudioTime(a) == 0);
            CHECK(QDMovieStart(a) == QDMovieNoErr && QDMovieAudioRate(a) == 1.0f);   // the sound plays with the movie
            QDMovieSetRate(a, 2 * QDMovieRateNormal); CHECK(QDMovieAudioRate(a) == 2.0f);
            QDMovieStop(a); CHECK(QDMovieAudioRate(a) == 0);
            // seeking moves the sound to the same time
            QDMovieSetTime(a, 300);
            for (int i = 0; i < 100 && labs(QDMovieAudioTime(a) - 300) > 15; i++) [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
            CHECK(labs(QDMovieAudioTime(a) - 300) <= 15);
            // at the end the movie and its sound stop
            QDMovieStart(a); fakeNow = 260.0; QDMovieTask(a);
            CHECK(QDMovieGetTime(a) == QDMovieGetDuration(a) && QDMovieGetRate(a) == 0 && QDMovieAudioRate(a) == 0 && QDMovieIsDone(a));
            QDMovieSetClock(NULL);
            QDMovieDispose(a);
        }
        // a movie with sound: the same frames and the tone (a second long) under them; the sound is cut where the pictures end
        {
            NSString *withSound = [dir stringByAppendingPathComponent:@"sound.mov"];
            QDRect fb; QDSetRect(&fb, 0, 0, 64, 48);
            QDGWorld *fw = QDNewGWorld(&fb);
            QDFillPixRect(QDGetGWorldPixMap(fw), &fb, 0xff2060c0);
            QDMovieWriter *mw = QDMovieWriterNew([withSound fileSystemRepresentation], 64, 48);
            CHECK(mw && QDMovieWriterSetSoundFile(mw, "/nonexistent.m4a") == QDMovieParamErr && QDMovieWriterSetSoundFile(mw, [junk fileSystemRepresentation]) == QDMovieParamErr);
            CHECK(mw && QDMovieWriterSetSoundFile(mw, [tone fileSystemRepresentation]) == QDMovieNoErr && QDMovieWriterSetSoundFile(mw, [tone fileSystemRepresentation]) == QDMovieParamErr);   // once
            for (int i = 0; mw && i < 5; i++) CHECK(QDMovieWriterAddFrame(mw, fw, 60) == QDMovieNoErr);        // half a second
            CHECK(mw && QDMovieWriterSetSoundFile(mw, [tone fileSystemRepresentation]) == QDMovieParamErr);    // too late
            CHECK(mw && QDMovieWriterFinish(mw) == QDMovieNoErr);
            QDMovie *sm = QDMovieOpenFile([withSound fileSystemRepresentation]);
            CHECK(sm != NULL);
            if (sm) {
                CHECK(QDMovieTrackTotal(sm) == 2 && QDMovieTrackCount(sm, QD_FOURCC('v', 'i', 'd', 'e')) == 1 && QDMovieTrackCount(sm, QD_FOURCC('s', 'o', 'u', 'n')) == 1);
                QDTrack *st = QDMovieIndTrack(sm, 1), *sv = NULL;
                for (int i = 1; i <= 2; i++) if (QDTrackMediaType(QDMovieIndTrack(sm, i)) == QD_FOURCC('s', 'o', 'u', 'n')) st = QDMovieIndTrack(sm, i); else sv = QDMovieIndTrack(sm, i);
                CHECK(st && sv && QDTrackDuration(st) >= 270 && QDTrackDuration(st) <= 420);     // about half a second, not the tone's whole second
                CHECK(QDMovieGetDuration(sm) >= 270 && QDMovieGetDuration(sm) <= 420);
                QDMovieDispose(sm);
            }
            QDDisposeGWorld(fw);
        }
        // editing: the five-frame movie (half a second) cut, trimmed and spliced; each result is a new file, read back for its length
        {
            NSString *src = [dir stringByAppendingPathComponent:@"sound.mov"], *out = [dir stringByAppendingPathComponent:@"edit.mov"];
            QDMovie *em = QDMovieOpenFile([src fileSystemRepresentation]);
            CHECK(em != NULL);
            if (em) {
                int32_t whole = QDMovieGetDuration(em);
                CHECK(QDMovieCopySegmentToFile(em, 0, 120, [out fileSystemRepresentation]) == QDMovieNoErr);
                QDMovie *r = QDMovieOpenFile([out fileSystemRepresentation]);
                CHECK(r && abs(QDMovieGetDuration(r) - 120) <= 30 && QDMovieTrackTotal(r) == 2);
                if (r) QDMovieDispose(r);
                CHECK(QDMovieDeleteSegmentToFile(em, 60, 120, [out fileSystemRepresentation]) == QDMovieNoErr);
                r = QDMovieOpenFile([out fileSystemRepresentation]);
                CHECK(r && abs(QDMovieGetDuration(r) - (whole - 120)) <= 30);
                if (r) QDMovieDispose(r);
                CHECK(QDMovieInsertSegmentToFile(em, 120, em, 0, 120, [out fileSystemRepresentation]) == QDMovieNoErr);
                r = QDMovieOpenFile([out fileSystemRepresentation]);
                CHECK(r && abs(QDMovieGetDuration(r) - (whole + 120)) <= 30);
                if (r) QDMovieDispose(r);
                CHECK(QDMovieCopySegmentToFile(em, 0, whole + 1, [out fileSystemRepresentation]) == QDMovieParamErr);
                CHECK(QDMovieCopySegmentToFile(em, -1, 10, [out fileSystemRepresentation]) == QDMovieParamErr);
                CHECK(QDMovieCopySegmentToFile(em, 0, 0, [out fileSystemRepresentation]) == QDMovieParamErr);
                CHECK(QDMovieDeleteSegmentToFile(em, 0, whole, [out fileSystemRepresentation]) == QDMovieParamErr);   // nothing left
                CHECK(QDMovieInsertSegmentToFile(em, whole + 1, em, 0, 10, [out fileSystemRepresentation]) == QDMovieParamErr);
                CHECK(QDMovieCopySegmentToFile(em, 0, 60, "/nonexistent/x.mov") == QDMovieParamErr);
                CHECK(QDMovieCopySegmentToFile(NULL, 0, 60, [out fileSystemRepresentation]) == QDMovieParamErr);
                QDMovieDispose(em);
            }
        }
        CHECK(QDMovieAudioRate(NULL) == -1 && QDMovieAudioTime(NULL) == -1 && QDMovieGetVolume(NULL) == 0);
        [[NSFileManager defaultManager] removeItemAtPath:dir error:nil];
        if (!fails) printf("qdmovie_test: ok\n");
    }
    return fails;
}
