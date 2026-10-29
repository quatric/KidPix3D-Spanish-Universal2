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

typedef struct { int64_t time; int32_t duration; } QDSampleInfo;

struct QDTrack {
    AVAssetTrack *track;
    NSMutableArray<NSData *> *sampleData;   // loaded on first use
    QDSampleInfo *samples;
    int32_t sampleCount;
    int samplesLoaded, samplesFailed;
    int enabled;
    QDMovie *movie;
};

struct QDMovie {
    AVURLAsset *asset;
    AVAssetImageGenerator *generator;
    AVPlayer *player;      // the audio, when the movie has an audio track
    QDTrack *tracks;       // every track in file order
    int trackCount;
    int16_t volume;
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
        NSArray<AVAssetTrack *> *all = [asset tracks];
        m->trackCount = (int)[all count];
        m->tracks = calloc((size_t)(m->trackCount ? m->trackCount : 1), sizeof(QDTrack));
        for (int i = 0; i < m->trackCount; i++) { m->tracks[i].track = [all[i] retain]; m->tracks[i].enabled = 1; m->tracks[i].movie = m; }
        m->box = m->natural;
        m->volume = QDMovieVolumeFull;
        if ([audio count]) {
            m->player = [[AVPlayer alloc] initWithPlayerItem:[AVPlayerItem playerItemWithAsset:asset]];
            m->player.volume = 1;
            m->player.actionAtItemEnd = AVPlayerActionAtItemEndPause;
        }
        return m;
    }
}

void QDMovieDispose(QDMovie *m)
{
    if (!m) return;
    for (int i = 0; i < m->trackCount; i++) { [m->tracks[i].track release]; [m->tracks[i].sampleData release]; free(m->tracks[i].samples); }
    free(m->tracks);
    [m->player pause];
    [m->player release];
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

int QDMovieTrackTotal(const QDMovie *m) { return m ? m->trackCount : 0; }
QDTrack *QDMovieIndTrack(const QDMovie *m, int index) { return m && index >= 1 && index <= m->trackCount ? &m->tracks[index - 1] : NULL; }

QDTrack *QDMovieTrackByID(const QDMovie *m, int32_t trackID)
{
    for (int i = 0; m && i < m->trackCount; i++) if ((int32_t)[m->tracks[i].track trackID] == trackID) return &m->tracks[i];
    return NULL;
}

int32_t QDTrackID(const QDTrack *t) { return t ? (int32_t)[t->track trackID] : 0; }

uint32_t QDTrackMediaType(const QDTrack *t)
{
    if (!t) return 0;
    NSString *type = [t->track mediaType];
    uint8_t c[4] = {' ', ' ', ' ', ' '};
    NSData *data = [type dataUsingEncoding:NSMacOSRomanStringEncoding];
    memcpy(c, [data bytes], MIN([data length], (NSUInteger)4));
    return QD_FOURCC(c[0], c[1], c[2], c[3]);
}

int32_t QDTrackDuration(const QDTrack *t)
{
    return t ? (int32_t)(CMTimeGetSeconds([t->track timeRange].duration) * QDMovieTimeScale + 0.5) : 0;
}

int32_t QDMediaTimeScale(const QDTrack *t) { return t ? (int32_t)[t->track naturalTimeScale] : 0; }

int32_t QDMediaDuration(const QDTrack *t)
{
    if (!t) return 0;
    CMTimeRange r = [t->track timeRange];
    return (int32_t)(CMTimeGetSeconds(r.duration) * [t->track naturalTimeScale] + 0.5);
}

int QDTrackDimensions(const QDTrack *t, double *width, double *height)
{
    if (!t || ![[t->track mediaType] isEqualToString:AVMediaTypeVideo]) return QDMovieParamErr;
    CGSize s = [t->track naturalSize];
    if (width) *width = s.width;
    if (height) *height = s.height;
    return QDMovieNoErr;
}

int QDTrackSetEnabled(QDTrack *t, int enabled)
{
    if (!t) return QDMovieParamErr;
    t->enabled = enabled != 0;
    // a disabled audio track is muted (any audio track of the movie that is still enabled keeps the sound on)
    BOOL anyAudio = NO;
    for (int i = 0; i < t->movie->trackCount; i++)
        if ([[t->movie->tracks[i].track mediaType] isEqualToString:AVMediaTypeAudio] && t->movie->tracks[i].enabled) anyAudio = YES;
    t->movie->player.muted = !anyAudio;
    return QDMovieNoErr;
}

int QDTrackGetEnabled(const QDTrack *t) { return t ? t->enabled : 0; }

int QDMediaGetSampleDescription(const QDTrack *t, QDSampleDescription *d)
{
    if (!t || !d) return QDMovieParamErr;
    NSArray *formats = [t->track formatDescriptions];
    if (![formats count]) return QDMovieNoMovie;
    CMFormatDescriptionRef f = (CMFormatDescriptionRef)formats[0];
    memset(d, 0, sizeof *d);
    d->format = (uint32_t)CMFormatDescriptionGetMediaSubType(f);
    if (CMFormatDescriptionGetMediaType(f) == kCMMediaType_Video) {
        CMVideoDimensions dim = CMVideoFormatDescriptionGetDimensions(f);
        d->width = (int16_t)dim.width; d->height = (int16_t)dim.height;
        d->depth = 24;   // the usual colour depth; the codec's own depth atom is not read
    } else if (CMFormatDescriptionGetMediaType(f) == kCMMediaType_Audio) {
        const AudioStreamBasicDescription *a = CMAudioFormatDescriptionGetStreamBasicDescription(f);
        if (a) { d->sampleRate = a->mSampleRate; d->channels = (int16_t)a->mChannelsPerFrame; d->bitsPerChannel = (int16_t)a->mBitsPerChannel; }
    }
    return QDMovieNoErr;
}

// Reads every sample of the track once (passthrough: the compressed data), unless it would pass the byte limit.
static void loadSamples(QDTrack *t)
{
    if (t->samplesLoaded || t->samplesFailed) return;
    @autoreleasepool {
        NSError *error = nil;
        AVAssetReader *reader = [AVAssetReader assetReaderWithAsset:t->movie->asset error:&error];
        AVAssetReaderTrackOutput *out = reader ? [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:t->track outputSettings:nil] : nil;
        if (!out || ![reader canAddOutput:out]) { t->samplesFailed = 1; return; }
        [reader addOutput:out];
        if (![reader startReading]) { t->samplesFailed = 1; return; }
        NSMutableArray<NSData *> *datas = [NSMutableArray array];
        int cap = 256, n = 0;
        QDSampleInfo *infos = malloc((size_t)cap * sizeof *infos);
        size_t bytes = 0;
        int32_t scale = (int32_t)[t->track naturalTimeScale];
        CMSampleBufferRef buffer;
        BOOL tooBig = NO;
        while ((buffer = [out copyNextSampleBuffer])) {
            CMBlockBufferRef block = CMSampleBufferGetDataBuffer(buffer);
            size_t length = block ? CMBlockBufferGetDataLength(block) : 0;
            CMItemCount count = CMSampleBufferGetNumSamples(buffer);
            if (block && count > 0) {
                NSMutableData *data = [NSMutableData dataWithLength:length];
                CMBlockBufferCopyDataBytes(block, 0, length, [data mutableBytes]);
                bytes += length;
                if (bytes > QDMovieMaxSampleBytes) tooBig = YES;
                // one buffer can hold several samples (audio packets): they share the data, each with its own time
                // QuickTime's sample table runs on decode time (a stream with reordered frames has presentation times out of order)
                CMTime start = CMSampleBufferGetDecodeTimeStamp(buffer), whole = CMSampleBufferGetDuration(buffer);
                if (!CMTIME_IS_VALID(start)) start = CMSampleBufferGetPresentationTimeStamp(buffer);
                for (CMItemCount k = 0; k < count && !tooBig; k++) {
                    if (n == cap) { cap *= 2; infos = realloc(infos, (size_t)cap * sizeof *infos); }
                    double per = CMTimeGetSeconds(whole) / count;
                    infos[n].time = (int64_t)((CMTimeGetSeconds(start) + per * k) * scale + 0.5);
                    infos[n].duration = (int32_t)(per * scale + 0.5);
                    [datas addObject:data];
                    n++;
                }
            }
            CFRelease(buffer);
            if (tooBig) break;
        }
        if (tooBig || n == 0) { free(infos); t->samplesFailed = 1; [reader cancelReading]; return; }
        t->samples = infos;
        t->sampleCount = n;
        t->sampleData = [datas retain];
        t->samplesLoaded = 1;
    }
}

int32_t QDMediaSampleCount(QDTrack *t)
{
    if (!t) return 0;
    loadSamples(t);
    return t->sampleCount;
}

int QDMediaGetSample(QDTrack *t, int32_t num, const uint8_t **data, size_t *size, int32_t *mediaTime, int32_t *duration)
{
    if (!t) return QDMovieParamErr;
    loadSamples(t);
    if (num < 1 || num > t->sampleCount) return QDMovieParamErr;
    if (data) *data = [t->sampleData[num - 1] bytes];
    if (size) *size = [t->sampleData[num - 1] length];
    if (mediaTime) *mediaTime = (int32_t)t->samples[num - 1].time;
    if (duration) *duration = t->samples[num - 1].duration;
    return QDMovieNoErr;
}

int32_t QDMediaTimeToSampleNum(QDTrack *t, int32_t mediaTime)
{
    if (!t) return 0;
    loadSamples(t);
    int32_t found = 0;
    for (int32_t i = 0; i < t->sampleCount; i++) {
        if (t->samples[i].time <= mediaTime && mediaTime < t->samples[i].time + t->samples[i].duration) { found = i + 1; break; }
    }
    return found;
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

static void audioSeek(QDMovie *m)
{
    if (!m->player) return;
    [m->player seekToTime:CMTimeMake(m->time, QDMovieTimeScale) toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero];
}

// Brings the audio player's rate in line with the movie's (it plays only while the movie does and the time is inside it).
static void audioRate(QDMovie *m)
{
    if (!m->player) return;
    if (m->rate != 0 && !(m->rate > 0 && m->time >= m->duration) && !(m->rate < 0 && m->time <= 0)) [m->player setRate:(float)m->rate / QDMovieRateNormal];
    else [m->player pause];
}

int QDMovieSetTime(QDMovie *m, int32_t t)
{
    if (!m) return QDMovieParamErr;
    m->time = t < 0 ? 0 : t > m->duration ? m->duration : t;
    m->exactTime = m->time;
    audioSeek(m);
    return QDMovieNoErr;
}

int QDMovieSetVolume(QDMovie *m, int16_t volume)
{
    if (!m) return QDMovieParamErr;
    m->volume = volume < 0 ? 0 : volume;
    float v = (float)m->volume / QDMovieVolumeFull;
    m->player.volume = v > 1 ? 1 : v;
    return QDMovieNoErr;
}

int16_t QDMovieGetVolume(const QDMovie *m) { return m ? m->volume : 0; }
float QDMovieAudioRate(const QDMovie *m) { return m && m->player ? m->player.rate : -1; }
int32_t QDMovieAudioTime(const QDMovie *m)
{
    if (!m || !m->player) return -1;
    double s = CMTimeGetSeconds([m->player currentTime]);
    return s < 0 ? 0 : (int32_t)(s * QDMovieTimeScale + 0.5);
}

int QDMovieSetRate(QDMovie *m, int32_t rate)
{
    if (!m) return QDMovieParamErr;
    m->rate = rate;
    m->lastClock = now();
    audioRate(m);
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
    BOOL wrapped = m->looping && (exact < m->exactTime || (m->rate < 0 && exact > m->exactTime));
    m->exactTime = exact;
    m->time = (int32_t)(exact + 0.5);
    if (m->time > m->duration) m->time = m->duration;
    // the sound follows: stopped at the ends with the movie, re-seeked after a wrap or when it has drifted
    if (m->player) {
        audioRate(m);
        int32_t at = QDMovieAudioTime(m);
        if (wrapped || (m->rate != 0 && labs(at - m->time) > QDMovieTimeScale / 5)) audioSeek(m);
    }
}

int32_t QDMovieGetTime(const QDMovie *m) { return m ? m->time : 0; }

int QDMovieTask(QDMovie *m)
{
    if (!m) return QDMovieParamErr;
    advance(m);   // the time moves even with nowhere to draw
    if (!m->generator) return QDMovieNoErr;   // audio only: nothing to draw, no GWorld needed
    BOOL videoOn = NO;
    for (int i = 0; i < m->trackCount; i++)
        if ([[m->tracks[i].track mediaType] isEqualToString:AVMediaTypeVideo] && m->tracks[i].enabled) videoOn = YES;
    if (!videoOn) return QDMovieNoErr;       // every video track is disabled: nothing is drawn
    if (!m->world) return QDMovieParamErr;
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


struct QDMovieWriter {
    AVAssetWriter *writer;
    AVAssetWriterInput *input;
    AVAssetWriterInput *audioInput;
    AVAssetReader *audioReader;
    AVAssetReaderTrackOutput *audioOutput;
    CMSampleBufferRef pendingAudio;   // read from the file, not yet appended
    int audioDone, started;
    AVAssetWriterInputPixelBufferAdaptor *adaptor;
    int width, height;
    int32_t ticks;       // the start time of the next frame
    int32_t lastTicks;   // the last frame's duration, which ends the movie
    int frames;
    int failed;
};

QDMovieWriter *QDMovieWriterNew(const char *path, int width, int height)
{
    if (!path || width < 2 || height < 2 || width > 8192 || height > 8192) return NULL;
    @autoreleasepool {
        NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path]];
        BOOL isDir = NO;
        if (![[NSFileManager defaultManager] fileExistsAtPath:[[url URLByDeletingLastPathComponent] path] isDirectory:&isDir] || !isDir) return NULL;
        [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
        NSError *error = nil;
        AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:url fileType:AVFileTypeQuickTimeMovie error:&error];
        if (!writer) return NULL;
        NSDictionary *settings = @{AVVideoCodecKey: AVVideoCodecTypeH264, AVVideoWidthKey: @(width), AVVideoHeightKey: @(height)};
        AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:settings];
        input.expectsMediaDataInRealTime = NO;
        NSDictionary *attrs = @{(id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA), (id)kCVPixelBufferWidthKey: @(width), (id)kCVPixelBufferHeightKey: @(height)};
        AVAssetWriterInputPixelBufferAdaptor *adaptor = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:input sourcePixelBufferAttributes:attrs];
        if (![writer canAddInput:input]) return NULL;
        [writer addInput:input];
        QDMovieWriter *w = calloc(1, sizeof *w);   // started with the first frame, once the sound (if any) is added
        w->writer = [writer retain]; w->input = [input retain]; w->adaptor = [adaptor retain];
        w->width = width; w->height = height;
        return w;
    }
}

int QDMovieWriterSetSoundFile(QDMovieWriter *w, const char *path)
{
    if (!w || !path || w->started || w->audioInput) return QDMovieParamErr;
    @autoreleasepool {
        AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:[NSString stringWithUTF8String:path]] options:nil];
        NSArray<AVAssetTrack *> *tracks = [asset tracksWithMediaType:AVMediaTypeAudio];
        if (![tracks count]) return QDMovieParamErr;
        int channels = 1;
        double rate = 44100;
        NSArray *formats = [tracks[0] formatDescriptions];
        if ([formats count]) {
            const AudioStreamBasicDescription *d = CMAudioFormatDescriptionGetStreamBasicDescription((CMAudioFormatDescriptionRef)formats[0]);
            if (d) { channels = (int)MIN(MAX(d->mChannelsPerFrame, 1u), 2u); rate = d->mSampleRate > 0 ? d->mSampleRate : 44100; }
        }
        if (rate < 22050) rate = 44100;   // the AAC encoder refuses the low rates (8000 Hz sounds): the reader converts
        NSError *error = nil;
        AVAssetReader *reader = [AVAssetReader assetReaderWithAsset:asset error:&error];
        NSDictionary *pcm = @{AVFormatIDKey: @(kAudioFormatLinearPCM), AVLinearPCMBitDepthKey: @16, AVLinearPCMIsFloatKey: @NO,
                              AVLinearPCMIsBigEndianKey: @NO, AVLinearPCMIsNonInterleaved: @NO, AVSampleRateKey: @(rate), AVNumberOfChannelsKey: @(channels)};
        AVAssetReaderTrackOutput *out = reader ? [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:tracks[0] outputSettings:pcm] : nil;
        if (!out || ![reader canAddOutput:out]) return QDMovieParamErr;
        [reader addOutput:out];
        NSDictionary *aac = @{AVFormatIDKey: @(kAudioFormatMPEG4AAC), AVSampleRateKey: @(rate), AVNumberOfChannelsKey: @(channels), AVEncoderBitRateKey: @(64000 * channels)};
        AVAssetWriterInput *input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio outputSettings:aac];
        input.expectsMediaDataInRealTime = NO;
        if (![w->writer canAddInput:input]) return QDMovieParamErr;
        [w->writer addInput:input];
        w->audioInput = [input retain]; w->audioReader = [reader retain]; w->audioOutput = [out retain];
        return QDMovieNoErr;
    }
}

// Starts the file: the writer and the audio reader, once (the inputs are all added by now).
static int startWriter(QDMovieWriter *w)
{
    if (w->started) return QDMovieNoErr;
    if (![w->writer startWriting]) { w->failed = 1; return QDMovieIOErr; }
    [w->writer startSessionAtSourceTime:kCMTimeZero];
    if (w->audioReader && ![w->audioReader startReading]) { w->audioDone = 1; }
    w->started = 1;
    return QDMovieNoErr;
}

// Appends the sound that belongs before `limit` seconds (everything when `all`), keeping the audio input fed beside the video; a buffer
// that starts at or after the end of the pictures (`endSeconds`, when the movie is finished) is dropped.
static void pumpAudio(QDMovieWriter *w, double limit, BOOL all)
{
    if (!w->audioInput || w->audioDone) return;
    for (;;) {
        if (!w->pendingAudio) w->pendingAudio = [w->audioOutput copyNextSampleBuffer];
        if (!w->pendingAudio) { w->audioDone = 1; return; }
        double at = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(w->pendingAudio));
        if (all && at >= (double)w->ticks / QDMovieTimeScale) { CFRelease(w->pendingAudio); w->pendingAudio = NULL; w->audioDone = 1; [w->audioReader cancelReading]; return; }
        if (!all && at > limit) return;
        while (!w->audioInput.readyForMoreMediaData) {
            if (!all) return;
            [NSThread sleepForTimeInterval:0.002];
        }
        [w->audioInput appendSampleBuffer:w->pendingAudio];
        CFRelease(w->pendingAudio);
        w->pendingAudio = NULL;
    }
}

int QDMovieWriterAddFrame(QDMovieWriter *w, QDGWorld *world, int32_t ticks)
{
    if (!w || !world || ticks <= 0 || w->failed) return QDMovieParamErr;
    QDPixMap *pm = QDGetGWorldPixMap(world);
    if (pm->bounds.right - pm->bounds.left < w->width || pm->bounds.bottom - pm->bounds.top < w->height) return QDMovieParamErr;
    if (startWriter(w) != QDMovieNoErr) return QDMovieIOErr;
    @autoreleasepool {
        while (!w->input.readyForMoreMediaData) { pumpAudio(w, (double)w->ticks / QDMovieTimeScale + 1.0, NO); [NSThread sleepForTimeInterval:0.002]; }
        CVPixelBufferRef buffer = NULL;
        if (CVPixelBufferPoolCreatePixelBuffer(NULL, w->adaptor.pixelBufferPool, &buffer) != kCVReturnSuccess || !buffer) { w->failed = 1; return QDMovieIOErr; }
        CVPixelBufferLockBaseAddress(buffer, 0);
        uint8_t *base = CVPixelBufferGetBaseAddress(buffer);
        size_t stride = CVPixelBufferGetBytesPerRow(buffer);
        for (int y = 0; y < w->height; y++) memcpy(base + y * stride, pm->pixels + (size_t)y * pm->rowWords, (size_t)w->width * 4);   // 0xAARRGGBB little endian is BGRA
        CVPixelBufferUnlockBaseAddress(buffer, 0);
        BOOL ok = [w->adaptor appendPixelBuffer:buffer withPresentationTime:CMTimeMake(w->ticks, QDMovieTimeScale)];
        CVPixelBufferRelease(buffer);
        if (!ok) { w->failed = 1; return QDMovieIOErr; }
    }
    w->ticks += ticks;
    w->lastTicks = ticks;
    w->frames++;
    pumpAudio(w, (double)w->ticks / QDMovieTimeScale + 1.0, NO);   // the sound a second ahead of the pictures
    return QDMovieNoErr;
}

int32_t QDMovieWriterDuration(const QDMovieWriter *w) { return w ? w->ticks : 0; }

int QDMovieWriterFinish(QDMovieWriter *w)
{
    if (!w) return QDMovieParamErr;
    int result = QDMovieNoErr;
    @autoreleasepool {
        if (w->frames == 0 || w->failed) {
            if (w->started) [w->writer cancelWriting];
            result = w->frames == 0 ? QDMovieNoMovie : QDMovieIOErr;
        } else {
            [w->input markAsFinished];
            pumpAudio(w, 0, YES);
            if (w->audioInput) [w->audioInput markAsFinished];
            [w->writer endSessionAtSourceTime:CMTimeMake(w->ticks, QDMovieTimeScale)];   // the last frame lasts its own duration
            dispatch_semaphore_t done = dispatch_semaphore_create(0);
            [w->writer finishWritingWithCompletionHandler:^{ dispatch_semaphore_signal(done); }];
            dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
            dispatch_release(done);
            result = w->writer.status == AVAssetWriterStatusCompleted ? QDMovieNoErr : QDMovieIOErr;
        }
    }
    if (w->pendingAudio) CFRelease(w->pendingAudio);
    [w->audioOutput release]; [w->audioReader release]; [w->audioInput release];
    [w->adaptor release]; [w->input release]; [w->writer release];
    free(w);
    return result;
}

// Exports a composition as a QuickTime movie without re-encoding.
static int exportComposition(AVMutableComposition *comp, const char *outPath)
{
    if (!outPath) return QDMovieParamErr;
    NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:outPath]];
    NSString *dir = [[url URLByDeletingLastPathComponent] path];
    BOOL isDir = NO;
    if (![[NSFileManager defaultManager] fileExistsAtPath:dir isDirectory:&isDir] || !isDir) return QDMovieParamErr;
    [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
    AVAssetExportSession *session = [[AVAssetExportSession alloc] initWithAsset:comp presetName:AVAssetExportPresetPassthrough];
    if (!session) return QDMovieIOErr;
    session.outputURL = url;
    session.outputFileType = AVFileTypeQuickTimeMovie;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    [session exportAsynchronouslyWithCompletionHandler:^{ dispatch_semaphore_signal(done); }];
    dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER);
    int err = session.status == AVAssetExportSessionStatusCompleted ? QDMovieNoErr : QDMovieIOErr;
    [session release];
    return err;
}

static CMTimeRange segmentRange(QDMovie *m, int32_t start, int32_t duration)
{
    return CMTimeRangeMake(CMTimeMake(start, QDMovieTimeScale), CMTimeMake(duration, QDMovieTimeScale));
}

static int segmentValid(QDMovie *m, int32_t start, int32_t duration)
{
    return m && start >= 0 && duration > 0 && (int64_t)start + duration <= m->duration;
}

// Appends `range` of every track of `m`'s asset into `comp` at `at`; the composition's tracks are made as needed, one per media type.
static int insertRange(AVMutableComposition *comp, QDMovie *m, CMTimeRange range, CMTime at)
{
    NSError *error = nil;
    return [comp insertTimeRange:range ofAsset:m->asset atTime:at error:&error] ? QDMovieNoErr : QDMovieIOErr;
}

int QDMovieCopySegmentToFile(QDMovie *src, int32_t start, int32_t duration, const char *outPath)
{
    if (!segmentValid(src, start, duration)) return QDMovieParamErr;
    @autoreleasepool {
        AVMutableComposition *comp = [AVMutableComposition composition];
        int err = insertRange(comp, src, segmentRange(src, start, duration), kCMTimeZero);
        return err ? err : exportComposition(comp, outPath);
    }
}

int QDMovieDeleteSegmentToFile(QDMovie *src, int32_t start, int32_t duration, const char *outPath)
{
    if (!segmentValid(src, start, duration)) return QDMovieParamErr;
    @autoreleasepool {
        AVMutableComposition *comp = [AVMutableComposition composition];
        int err = QDMovieNoErr;
        if (start > 0) err = insertRange(comp, src, segmentRange(src, 0, start), kCMTimeZero);
        int32_t tail = src->duration - start - duration;
        if (!err && tail > 0) err = insertRange(comp, src, segmentRange(src, start + duration, tail), CMTimeMake(start, QDMovieTimeScale));
        if (!err && CMTimeCompare(comp.duration, kCMTimeZero) == 0) return QDMovieParamErr;   // nothing would be left
        return err ? err : exportComposition(comp, outPath);
    }
}

int QDMovieInsertSegmentToFile(QDMovie *dst, int32_t at, QDMovie *from, int32_t srcStart, int32_t srcDuration, const char *outPath)
{
    if (!dst || at < 0 || at > dst->duration || !segmentValid(from, srcStart, srcDuration)) return QDMovieParamErr;
    @autoreleasepool {
        AVMutableComposition *comp = [AVMutableComposition composition];
        int err = QDMovieNoErr;
        if (at > 0) err = insertRange(comp, dst, segmentRange(dst, 0, at), kCMTimeZero);
        if (!err) err = insertRange(comp, from, segmentRange(from, srcStart, srcDuration), CMTimeMake(at, QDMovieTimeScale));
        int32_t tail = dst->duration - at;
        if (!err && tail > 0) err = insertRange(comp, dst, segmentRange(dst, at, tail), CMTimeMake(at + srcDuration, QDMovieTimeScale));
        return err ? err : exportComposition(comp, outPath);
    }
}
