#import "KPSlideShowView.h"
#import "KPSoundPlayer.h"
#import <AVFoundation/AVFoundation.h>

@interface KPSlideShowView () <AVSpeechSynthesizerDelegate>
@end

@implementation KPSlideShowView {
    KPSlideShow *_show;
    NSUInteger _index;
    double _elapsed;
    BOOL _paused, _finished, _loops, _manual;
    KPTransition _transition, _kind;            // the show's, and the one out of the current slide (the next slide's own, else the show's)
    double _transitionSeconds, _kindSeconds;
    NSInteger _resolvedFor;                     // the slide _kind was worked out for, -1 for none
    BOOL _soundEnabled, _soundStarted;
    NSUInteger _soundStartCount;
    NSInteger _lastSoundIndex;
    KPSoundPlayer *_soundPlayer;
    NSTimer *_timer;
    void (^_stopHandler)(void);
    void (^_transitionHandler)(KPTransition, NSUInteger);
    NSInteger _transitionFired;                 // the slide whose transition has been announced, -1 for none
    BOOL _readsText, _readDone;                 // the show's Play Text; the current slide's words have been read
    NSInteger _readingIndex, _lastTextIndex;    // the slide whose words are being read (-1 none), the last slide read
    double _readDoneAt;                         // seconds into the slide when its reading ended
    NSUInteger _textStartCount;
    NSString *_voiceIdentifier;
    NSString *(^_textFilter)(NSString *);
    AVSpeechSynthesizer *_speech;
    AVSpeechUtterance *_utterance;
}

- (id)initWithFrame:(NSRect)frame slideShow:(KPSlideShow *)show
{
    if ((self = [super initWithFrame:frame])) { _show = [[show slideShowWithoutBlanks] retain]; _transitionSeconds = 0.4; _soundEnabled = YES; _lastSoundIndex = -1; _transitionFired = -1; _resolvedFor = -1; _readingIndex = _lastTextIndex = -1; }
    return self;
}

- (void)dealloc
{
    [_timer invalidate];
    [_speech stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    _speech.delegate = nil;
    [_speech release];
    [_utterance release];
    [_voiceIdentifier release];
    [_textFilter release];
    [_soundPlayer release];
    [_show release];
    [_stopHandler release];
    [_backgroundColor release];
    [super dealloc];
}

- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isFlipped { return NO; }
- (NSUInteger)currentIndex { return _index; }
- (double)slideElapsed { return _elapsed; }
- (KPTransition)transition { return _transition; }
- (void)setTransition:(KPTransition)kind { _transition = kind; _resolvedFor = -1; }
- (double)transitionSeconds { return _transitionSeconds; }
- (void)setTransitionSeconds:(double)seconds { _transitionSeconds = MAX(0.1, MIN(3, seconds)); _resolvedFor = -1; }

// The transition out of the current slide is the one into the next: its own (No Transition the shortest cut there is, Random one picked each
// time the slide is reached, a transition for 0.4 seconds if it is the fade, else 1), or the show's.
- (void)resolveTransition
{
    if (_resolvedFor == (NSInteger)_index || ![_show count]) return;
    _resolvedFor = (NSInteger)_index;
    NSInteger own = [_show transitionAtIndex:(_index + 1) % [_show count]];
    if (own == KPSlideRandomTransition) own = (NSInteger)arc4random_uniform(KPTransitionCount);
    if (own == KPSlideShowsTransition) { _kind = _transition; _kindSeconds = _transitionSeconds; }
    else if (own < 0) { _kind = KPTransitionFade; _kindSeconds = 0.1; }
    else { _kind = (KPTransition)own; _kindSeconds = own == KPTransitionFade ? 0.4 : 1.0; }
}

- (KPTransition)currentTransition { [self resolveTransition]; return _kind; }
- (BOOL)soundEnabled { return _soundEnabled; }
- (void)setSoundEnabled:(BOOL)on { _soundEnabled = on; if (!on) [_soundPlayer stop]; }
- (NSUInteger)soundStartCount { return _soundStartCount; }
- (NSInteger)lastSoundIndex { return _lastSoundIndex; }

// Whether the current slide's sound plays: its own Play Sound option, else the show's (soundEnabled).
- (BOOL)slideSoundOn
{
    NSInteger audio = [_show audioAtIndex:_index];
    return audio == KPSlideShowsAudio ? _soundEnabled : (audio & KPSlideAudioSound) != 0;
}

// Whether the current slide's words are read: its own Play Text option, else the show's (readsText).
- (BOOL)slideTextOn
{
    NSInteger audio = [_show audioAtIndex:_index];
    return audio == KPSlideShowsAudio ? _readsText : (audio & KPSlideAudioText) != 0;
}

- (BOOL)readsText { return _readsText; }
- (void)setReadsText:(BOOL)on { _readsText = on; }
- (NSString *)voiceIdentifier { return _voiceIdentifier; }
- (void)setVoiceIdentifier:(NSString *)voice { [_voiceIdentifier release]; _voiceIdentifier = [voice copy]; }
- (NSString *(^)(NSString *))textFilter { return _textFilter; }
- (void)setTextFilter:(NSString *(^)(NSString *))filter { [_textFilter release]; _textFilter = [filter copy]; }
- (NSUInteger)textStartCount { return _textStartCount; }
- (NSInteger)lastTextIndex { return _lastTextIndex; }
- (BOOL)isReadingText { return _readingIndex == (NSInteger)_index && !_readDone; }

// Reads the current slide's words, when it has some and they are read (the speech itself not with KP3D_NOSOUND; textReadingFinished then
// ends the reading, as the speech's end does).
- (void)startSlideText
{
    [_speech stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    _readingIndex = -1;
    _readDone = NO;
    NSString *text = [_show textAtIndex:_index];
    if (![self slideTextOn] || ![text length]) return;
    _readingIndex = (NSInteger)_index;
    _lastTextIndex = (NSInteger)_index;
    _textStartCount++;
    if (getenv("KP3D_NOSOUND")) return;
    if (!_speech) { _speech = [[AVSpeechSynthesizer alloc] init]; _speech.delegate = self; }
    [_utterance release];
    _utterance = [[AVSpeechUtterance speechUtteranceWithString:_textFilter ? _textFilter(text) : text] retain];
    if (_voiceIdentifier) _utterance.voice = [AVSpeechSynthesisVoice voiceWithIdentifier:_voiceIdentifier];
    [_speech speakUtterance:_utterance];
}

- (void)textReadingFinished
{
    if (_readingIndex != (NSInteger)_index || _readDone) return;
    _readDone = YES;
    _readDoneAt = _elapsed;
}

- (void)speechSynthesizer:(AVSpeechSynthesizer *)synthesizer didFinishSpeechUtterance:(AVSpeechUtterance *)utterance
{
    if (utterance == _utterance) [self textReadingFinished];
}

// Starts the current slide's sound, if it has one and it plays, and the reading of its words.
- (void)startSlideSound
{
    [self startSlideText];
    if (![self slideSoundOn] || ![_show hasSoundAtIndex:_index]) { [_soundPlayer stop]; return; }
    _soundStartCount++;
    _lastSoundIndex = (NSInteger)_index;
    if (!_soundPlayer) _soundPlayer = [[KPSoundPlayer alloc] init];
    NSData *pcm = [_show soundSamplesAtIndex:_index];
    [_soundPlayer playSamples:[pcm bytes] count:[pcm length] / sizeof(int16_t) rate:[_show soundRateAtIndex:_index]];
}

- (void (^)(KPTransition, NSUInteger))transitionHandler { return _transitionHandler; }
- (void)setTransitionHandler:(void (^)(KPTransition, NSUInteger))handler { [_transitionHandler release]; _transitionHandler = [handler copy]; }

// Announces a transition once, when it starts (the fade passes 0).
- (void)announceTransition
{
    if (_transitionFired == (NSInteger)_index || [self fade] <= 0) return;
    _transitionFired = (NSInteger)_index;
    if (_transitionHandler) _transitionHandler([self currentTransition], _index);
}

- (BOOL)loops { return _loops; }
- (void)setLoops:(BOOL)on { _loops = on; }
- (BOOL)manualAdvance { return _manual; }
- (void)setManualAdvance:(BOOL)on { _manual = on; }
- (BOOL)paused { return _paused; }
- (void)setPaused:(BOOL)on { _paused = on; }
- (BOOL)finished { return _finished; }
- (void (^)(void))stopHandler { return _stopHandler; }
- (void)setStopHandler:(void (^)(void))handler { [_stopHandler release]; _stopHandler = [handler copy]; }

- (BOOL)hasNext { return _index + 1 < [_show count] || (_loops && [_show count] > 1); }

// How the current slide gives way: Click to Advance makes every slide wait for a click or a key, else the slide's own way.
- (KPSlideAdvance)currentAdvance { return _manual ? KPSlideAdvanceClick : [_show advanceAtIndex:_index]; }

// How long the current slide stays: its seconds, its sound's length when it waits for its sound (and sounds play), for ever when it waits for a
// click or a key.
- (double)slideLength
{
    KPSlideAdvance advance = [self currentAdvance];
    if (advance == KPSlideAdvanceClick || advance == KPSlideAdvanceKey) return INFINITY;
    if (advance == KPSlideAdvanceText && _readingIndex == (NSInteger)_index) {      // until its words have been read, then the transition out
        if (!_readDone) return INFINITY;
        [self resolveTransition];
        return _readDoneAt + ([self hasNext] ? _kindSeconds : 0);
    }
    double sound = advance == KPSlideAdvanceSound && [self slideSoundOn] ? [_show soundSecondsAtIndex:_index] : 0;
    return sound > 0 ? sound : [_show secondsAtIndex:_index];
}

- (double)fade
{
    if (![self hasNext] || _finished) return 0;
    [self resolveTransition];
    double length = [self slideLength];
    if (isinf(length)) return 0;
    double left = length - _elapsed;
    double span = MIN(_kindSeconds, length);
    return left >= span ? 0 : MAX(0, MIN(1, 1 - left / span));
}

- (void)finish
{
    _finished = YES;
    [self stop];
    if (_stopHandler) _stopHandler();
}

- (void)tickBy:(double)seconds
{
    if (_paused || _finished || ![_show count] || seconds <= 0) return;
    if (!_soundStarted) { _soundStarted = YES; [self startSlideSound]; }
    if (isinf([self slideLength])) return;       // the slide waits for a click or key
    _elapsed += seconds;
    [self announceTransition];
    for (double length = [self slideLength]; !_finished && !isinf(length) && _elapsed >= length; length = [self slideLength]) {
        _elapsed -= length;
        if ([self hasNext]) { _index = (_index + 1) % [_show count]; _transitionFired = -1; [self startSlideSound]; if (isinf([self slideLength])) _elapsed = 0; }
        else { _elapsed = length; [self finish]; }
    }
    [self setNeedsDisplay:YES];
}

- (void)nextSlide
{
    if (_finished || ![self hasNext]) return;
    _index = (_index + 1) % [_show count];
    _elapsed = 0;
    _soundStarted = YES;
    [self startSlideSound];
    [self setNeedsDisplay:YES];
}

- (void)previousSlide
{
    if (_finished) return;
    if (_index > 0) _index--;
    else if (_loops && [_show count] > 1) _index = [_show count] - 1;
    _elapsed = 0;
    _soundStarted = YES;
    [self startSlideSound];
    [self setNeedsDisplay:YES];
}

- (void)start
{
    if (_timer || _finished) return;
    if (!_soundStarted) { _soundStarted = YES; [self startSlideSound]; }
    _timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30 target:self selector:@selector(timerTick:) userInfo:nil repeats:YES];
}

- (void)stop { [_timer invalidate]; _timer = nil; [_soundPlayer stop]; [_speech stopSpeakingAtBoundary:AVSpeechBoundaryImmediate]; }
- (void)timerTick:(NSTimer *)timer { [self tickBy:1.0 / 30]; }

- (BOOL)acceptsFirstMouse:(NSEvent *)event { return YES; }

- (void)mouseDown:(NSEvent *)event
{
    if ([self currentAdvance] != KPSlideAdvanceClick) { [super mouseDown:event]; return; }
    if ([event clickCount] >= 2) { [self stop]; if (_stopHandler) _stopHandler(); return; }      // "A double-click will stop the Slide Show playing."
    if ([self hasNext]) [self nextSlide]; else [self finish];
}

- (void)keyDown:(NSEvent *)event
{
    NSString *chars = [event characters];
    unichar k = [chars length] ? [chars characterAtIndex:0] : 0;
    if (k == ' ' || k == NSRightArrowFunctionKey) [self nextSlide];
    else if (k == NSLeftArrowFunctionKey) [self previousSlide];
    else if (k == 'p' || k == 'P') _paused = !_paused;
    else if (k == 27) { [self stop]; if (_stopHandler) _stopHandler(); }
    else if ([self currentAdvance] == KPSlideAdvanceKey || _manual) { if ([self hasNext]) [self nextSlide]; else [self finish]; }      // any key but Escape
    else [super keyDown:event];
}

static void DrawFitted(CGContextRef cx, CGImageRef image, NSRect bounds, CGFloat alpha)
{
    if (!image) return;
    double iw = (double)CGImageGetWidth(image), ih = (double)CGImageGetHeight(image), scale = MIN(bounds.size.width / iw, bounds.size.height / ih);
    CGContextSetAlpha(cx, alpha);
    CGContextDrawImage(cx, CGRectMake((bounds.size.width - iw * scale) / 2, (bounds.size.height - ih * scale) / 2, iw * scale, ih * scale), image);
    CGContextSetAlpha(cx, 1);
}

- (void)drawRect:(NSRect)dirty
{
    NSRect bounds = [self bounds];
    [(_backgroundColor ?: [NSColor blackColor]) set];
    NSRectFill(bounds);
    CGContextRef cx = [[NSGraphicsContext currentContext] CGContext];
    DrawFitted(cx, [_show pageAtIndex:_index], bounds, 1);
    double fade = [self fade];
    if (fade <= 0) return;
    NSUInteger next = (_index + 1) % [_show count];
    if (_kind == KPTransitionFade) { DrawFitted(cx, [_show pageAtIndex:next], bounds, (CGFloat)fade); return; }
    // the next slide shows through where the outgoing one has been cleared: draw it, then the outgoing one with the transition applied
    DrawFitted(cx, [_show pageAtIndex:next], bounds, 1);
    long w = (long)bounds.size.width, h = (long)bounds.size.height;
    if (w < 1 || h < 1) return;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef source = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGContextRef result = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (source && result) {
        NSColor *back = [(_backgroundColor ?: [NSColor blackColor]) colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
        CGContextSetRGBFillColor(source, [back redComponent], [back greenComponent], [back blueComponent], 1);
        CGContextFillRect(source, CGRectMake(0, 0, w, h));                                    // the outgoing slide keeps its black letterbox
        DrawFitted(source, [_show pageAtIndex:_index], NSMakeRect(0, 0, w, h), 1);
        // the memory rows of a bitmap context run from the top, as the transitions' snapshots do
        KPTransitionApply(_kind, fade, CGBitmapContextGetData(source), CGBitmapContextGetData(result), w, h, CGBitmapContextGetBytesPerRow(source));
        CGImageRef over = CGBitmapContextCreateImage(result);
        CGContextDrawImage(cx, bounds, over);
        CGImageRelease(over);
    }
    if (source) CGContextRelease(source);
    if (result) CGContextRelease(result);
}

@end

@implementation KPSlideShowPrintView {
    KPSlideShow *_show;
    NSSize _page;
}

- (id)initWithSlideShow:(KPSlideShow *)show pageSize:(NSSize)size
{
    show = [show slideShowWithoutBlanks];      // the blank holders are not printed
    if (!(self = [super initWithFrame:NSMakeRect(0, 0, size.width, size.height * MAX([show count], 1))])) return nil;   // all the pages stacked
    _show = [show retain];
    _page = size;
    return self;
}

- (void)dealloc { [_show release]; [super dealloc]; }
- (BOOL)isFlipped { return YES; }
- (NSUInteger)pageCount { return [_show count]; }
- (BOOL)knowsPageRange:(NSRangePointer)range { *range = NSMakeRange(1, MAX([_show count], 1)); return YES; }
- (NSRect)rectForPage:(NSInteger)page
{
    // page n is drawn at the offset the printer will use: the view is as tall as all the pages stacked
    return NSMakeRect(0, (page - 1) * _page.height, _page.width, _page.height);
}

- (void)drawRect:(NSRect)dirty
{
    CGContextRef g = [[NSGraphicsContext currentContext] CGContext];
    for (NSUInteger i = 0; i < [_show count]; i++) {
        NSRect page = [self rectForPage:(NSInteger)i + 1];
        if (!NSIntersectsRect(page, dirty)) continue;
        CGImageRef image = [_show pageAtIndex:i];
        if (!image) continue;
        double w = (double)CGImageGetWidth(image), h = (double)CGImageGetHeight(image);
        double scale = MIN(page.size.width / w, page.size.height / h);
        NSRect to = NSMakeRect(NSMidX(page) - w * scale / 2, NSMidY(page) - h * scale / 2, w * scale, h * scale);
        CGContextSaveGState(g);
        CGContextTranslateCTM(g, to.origin.x, to.origin.y + to.size.height);   // the view is flipped: draw the image upright
        CGContextScaleCTM(g, 1, -1);
        CGContextDrawImage(g, CGRectMake(0, 0, to.size.width, to.size.height), image);
        CGContextRestoreGState(g);
    }
}

@end
