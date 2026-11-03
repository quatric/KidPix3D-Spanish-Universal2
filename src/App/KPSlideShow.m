#import "KPSlideShow.h"
#import "KPTransition.h"
#import <ImageIO/ImageIO.h>
#include "../MHK/MHK.h"
#include "../MHK/MHKWriter.h"
#include "../MHK/MHKScript.h"
#import <AVFoundation/AVFoundation.h>
#import "../MHK/MHKImage.h"
#include "../QuickDraw/QDMovie.h"
#include "../QuickDraw/QDGWorld.h"

@interface KPSlideShow ()
- (void)forgetEdits;
@end

@implementation KPSlideShow {
    NSMutableArray *_pages;     // dictionaries: @"image" (a CGImage in an NSValue pointer), @"seconds"
    NSMutableArray *_undo;      // whole-show snapshots (arrays of the same page dictionaries, each image retained once more), oldest first
    NSMutableArray *_redo;
    int _quiet;                 // above 0 while one edit is made of several mutator calls (only the first takes a snapshot)
}

#define KPSlideShowUndoDepth 20

static NSArray *Snapshot(NSArray *pages)
{
    for (NSDictionary *p in pages) CGImageRetain([p[@"image"] pointerValue]);
    return [[pages copy] autorelease];
}

static void DropSnapshot(NSArray *pages) { for (NSDictionary *p in pages) CGImageRelease([p[@"image"] pointerValue]); }

static double Clamp(double s) { return MAX(0.5, MIN(60.0, s)); }

- (instancetype)init
{
    if ((self = [super init])) { _pages = [[NSMutableArray alloc] init]; _undo = [[NSMutableArray alloc] init]; _redo = [[NSMutableArray alloc] init]; }
    return self;
}

- (void)dealloc
{
    for (NSDictionary *p in _pages) CGImageRelease([p[@"image"] pointerValue]);
    [_pages release];
    for (NSArray *a in _undo) DropSnapshot(a);
    for (NSArray *a in _redo) DropSnapshot(a);
    [_undo release];
    [_redo release];
    [super dealloc];
}

- (NSUInteger)count { return [_pages count]; }

// Undo and redo of slide edits (the console's blue arrows): every edit (add, insert, remove, move, time, sound) first keeps the whole list,
// a new edit forgets the redo states, and 20 steps are kept. An undo swaps the list with the newest kept one, so images change owner without extra retains.
- (void)beginEdit
{
    if (_quiet) return;
    [_undo addObject:Snapshot(_pages)];
    if ([_undo count] > KPSlideShowUndoDepth) { DropSnapshot(_undo[0]); [_undo removeObjectAtIndex:0]; }
    for (NSArray *a in _redo) DropSnapshot(a);
    [_redo removeAllObjects];
}

- (void)forgetEdits
{
    for (NSArray *a in _undo) DropSnapshot(a);
    for (NSArray *a in _redo) DropSnapshot(a);
    [_undo removeAllObjects];
    [_redo removeAllObjects];
}

- (BOOL)canUndo { return [_undo count] > 0; }
- (BOOL)canRedo { return [_redo count] > 0; }

- (BOOL)swapWith:(NSMutableArray *)from keeping:(NSMutableArray *)to
{
    if (![from count]) return NO;
    [to addObject:Snapshot(_pages)];
    DropSnapshot(_pages);               // the list's own retains go; the snapshot just taken holds the images now
    [_pages setArray:[from lastObject]];   // the older snapshot's retains become the list's
    [from removeLastObject];
    return YES;
}

- (BOOL)undo { return [self swapWith:_undo keeping:_redo]; }
- (BOOL)redo { return [self swapWith:_redo keeping:_undo]; }

- (BOOL)insertPage:(CGImageRef)image seconds:(double)seconds atIndex:(NSUInteger)index
{
    if (!image || index > [_pages count] || [_pages count] >= 1000) return NO;
    [self beginEdit];
    [_pages insertObject:@{@"image": [NSValue valueWithPointer:CGImageRetain(image)], @"seconds": @(Clamp(seconds))} atIndex:index];
    return YES;
}

- (BOOL)addPage:(CGImageRef)image seconds:(double)seconds { return [self insertPage:image seconds:seconds atIndex:[_pages count]]; }

- (BOOL)isBlankAtIndex:(NSUInteger)index { return index < [_pages count] && !_pages[index][@"image"]; }

- (BOOL)addPage:(CGImageRef)image seconds:(double)seconds atHolder:(NSUInteger)holder
{
    if (!image || holder >= 1000) return NO;
    if (holder < [_pages count] && ![self isBlankAtIndex:holder]) return [self insertPage:image seconds:seconds atIndex:holder];
    [self beginEdit];
    _quiet++;
    while ([_pages count] < holder) [_pages addObject:@{}];      // the holders between are blank
    BOOL ok = holder < [_pages count] ? [self replacePageAtIndex:holder withImage:image] && [self setSeconds:seconds atIndex:holder] : [self addPage:image seconds:seconds];
    _quiet--;
    return ok;
}

// No blank holders after the last slide: they are only empty holders.
- (void)trimBlanks { while ([_pages count] && !_pages.lastObject[@"image"]) [_pages removeLastObject]; }

- (KPSlideShow *)slideShowWithoutBlanks
{
    if (![_pages filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"image == nil"]].count) return self;
    KPSlideShow *shown = [[[KPSlideShow alloc] init] autorelease];
    for (NSDictionary *p in _pages)
        if (p[@"image"]) { CGImageRetain([p[@"image"] pointerValue]); [shown->_pages addObject:p]; }
    return shown;
}

- (BOOL)replacePageAtIndex:(NSUInteger)index withImage:(CGImageRef)image
{
    if (!image || index >= [_pages count]) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    CGImageRef old = [page[@"image"] pointerValue];
    page[@"image"] = [NSValue valueWithPointer:CGImageRetain(image)];
    if (!page[@"seconds"]) page[@"seconds"] = @3.0;      // a blank holder filled
    _pages[index] = page;
    CGImageRelease(old);
    return YES;
}

- (NSString *)nameAtIndex:(NSUInteger)index { return index < [_pages count] ? _pages[index][@"name"] : nil; }

- (BOOL)setName:(NSString *)name atIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if ([name length]) page[@"name"] = [[name copy] autorelease]; else [page removeObjectForKey:@"name"];
    _pages[index] = page;
    return YES;
}

- (NSString *)textAtIndex:(NSUInteger)index { return index < [_pages count] ? _pages[index][@"text"] : nil; }

- (BOOL)setText:(NSString *)text atIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if ([text length]) page[@"text"] = [[text copy] autorelease]; else [page removeObjectForKey:@"text"];
    _pages[index] = page;
    return YES;
}

- (BOOL)removePageAtIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    [self beginEdit];
    CGImageRelease([_pages[index][@"image"] pointerValue]);
    [_pages removeObjectAtIndex:index];
    [self trimBlanks];
    return YES;
}

- (BOOL)movePageFromIndex:(NSUInteger)from toIndex:(NSUInteger)to
{
    if (from >= [_pages count] || to >= [_pages count]) return NO;
    [self beginEdit];
    id page = [[_pages[from] retain] autorelease];
    [_pages removeObjectAtIndex:from];
    [_pages insertObject:page atIndex:to];
    [self trimBlanks];
    return YES;
}

- (BOOL)setSecondsForAllSlides:(double)seconds
{
    if (![_pages count]) return NO;
    [self beginEdit];
    _quiet++;
    for (NSUInteger i = 0; i < [_pages count]; i++) if (![self isBlankAtIndex:i]) [self setSeconds:seconds atIndex:i];
    _quiet--;
    return YES;
}

- (BOOL)movePage:(NSUInteger)from before:(NSUInteger)index
{
    if (from >= [_pages count] || index > [_pages count]) return NO;
    NSUInteger to = index > from ? index - 1 : index;      // taking the slide out shifts what is after it
    return [self movePageFromIndex:from toIndex:to];
}

- (CGImageRef)pageAtIndex:(NSUInteger)index { return index < [_pages count] ? [_pages[index][@"image"] pointerValue] : NULL; }
- (double)secondsAtIndex:(NSUInteger)index { return index < [_pages count] ? [_pages[index][@"seconds"] doubleValue] : 0; }

- (BOOL)setSeconds:(double)seconds atIndex:(NSUInteger)index
{
    if (index >= [_pages count] || [self isBlankAtIndex:index]) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    page[@"seconds"] = @(Clamp(seconds));
    _pages[index] = page;
    return YES;
}

static BOOL ValidTransition(NSInteger kind) { return kind == KPSlideShowsTransition || kind == KPSlideNoTransition || kind == KPSlideRandomTransition || (kind >= 0 && kind < KPTransitionCount); }

- (NSInteger)transitionAtIndex:(NSUInteger)index
{
    NSNumber *kind = index < [_pages count] ? _pages[index][@"transition"] : nil;
    return kind ? [kind integerValue] : KPSlideShowsTransition;
}

- (BOOL)setTransition:(NSInteger)kind atIndex:(NSUInteger)index
{
    if (index >= [_pages count] || !ValidTransition(kind)) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if (kind == KPSlideShowsTransition) [page removeObjectForKey:@"transition"];
    else page[@"transition"] = @(kind);
    _pages[index] = page;
    return YES;
}

- (NSInteger)transitionSoundAtIndex:(NSUInteger)index
{
    NSNumber *sound = index < [_pages count] ? _pages[index][@"transitionSound"] : nil;
    return sound ? [sound integerValue] : KPSlideShowsTransitionSound;
}

- (BOOL)setTransitionSound:(NSInteger)sound atIndex:(NSUInteger)index
{
    if (index >= [_pages count] || !(sound == KPSlideShowsTransitionSound || (sound >= KPSlideRandomSound && sound < 30))) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if (sound == KPSlideShowsTransitionSound) [page removeObjectForKey:@"transitionSound"];
    else page[@"transitionSound"] = @(sound);
    _pages[index] = page;
    return YES;
}

- (BOOL)setTransitionForAllSlides:(NSInteger)kind
{
    if (![_pages count] || !ValidTransition(kind)) return NO;
    [self beginEdit];
    _quiet++;
    for (NSUInteger i = 0; i < [_pages count]; i++) { [self setTransition:kind atIndex:i]; [self setTransitionSound:KPSlideShowsTransitionSound atIndex:i]; }      // the sounds go with the transitions
    _quiet--;
    return YES;
}

- (KPSlideAdvance)advanceAtIndex:(NSUInteger)index
{
    NSNumber *advance = index < [_pages count] ? _pages[index][@"advance"] : nil;
    return advance ? (KPSlideAdvance)[advance integerValue] : KPSlideAdvanceTimer;
}

- (BOOL)setAdvance:(KPSlideAdvance)advance atIndex:(NSUInteger)index
{
    if (index >= [_pages count] || advance < KPSlideAdvanceTimer || advance > KPSlideAdvanceSound) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if (advance == KPSlideAdvanceTimer) [page removeObjectForKey:@"advance"];
    else page[@"advance"] = @(advance);
    _pages[index] = page;
    return YES;
}

- (BOOL)setAdvanceForAllSlides:(KPSlideAdvance)advance
{
    if (![_pages count] || advance < KPSlideAdvanceTimer || advance > KPSlideAdvanceSound) return NO;
    [self beginEdit];
    _quiet++;
    for (NSUInteger i = 0; i < [_pages count]; i++) [self setAdvance:advance atIndex:i];
    _quiet--;
    return YES;
}

static BOOL ValidAudio(NSInteger audio) { return audio == KPSlideShowsAudio || (audio >= 0 && audio <= (KPSlideAudioSound | KPSlideAudioText)); }

- (NSInteger)audioAtIndex:(NSUInteger)index
{
    NSNumber *audio = index < [_pages count] ? _pages[index][@"audio"] : nil;
    return audio ? [audio integerValue] : KPSlideShowsAudio;
}

- (BOOL)setAudio:(NSInteger)audio atIndex:(NSUInteger)index
{
    if (index >= [_pages count] || !ValidAudio(audio)) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if (audio == KPSlideShowsAudio) [page removeObjectForKey:@"audio"];
    else page[@"audio"] = @(audio);
    _pages[index] = page;
    return YES;
}

- (BOOL)setAudioForAllSlides:(NSInteger)audio
{
    if (![_pages count] || !ValidAudio(audio)) return NO;
    [self beginEdit];
    _quiet++;
    for (NSUInteger i = 0; i < [_pages count]; i++) [self setAudio:audio atIndex:i];
    _quiet--;
    return YES;
}

- (double)soundSecondsAtIndex:(NSUInteger)index
{
    unsigned rate = [self soundRateAtIndex:index];
    return rate ? [[self soundSamplesAtIndex:index] length] / sizeof(int16_t) / (double)rate : 0;
}

- (BOOL)setSoundSamples:(const int16_t *)samples count:(size_t)count rate:(unsigned)rate atIndex:(NSUInteger)index
{
    if (index >= [_pages count]) return NO;
    if (samples && count && (!rate || rate > 0xffff || count > (1u << 26))) return NO;
    [self beginEdit];
    NSMutableDictionary *page = [NSMutableDictionary dictionaryWithDictionary:_pages[index]];
    if (!samples || !count) [page removeObjectForKey:@"pcm"], [page removeObjectForKey:@"rate"];
    else { page[@"pcm"] = [NSData dataWithBytes:samples length:count * sizeof(int16_t)]; page[@"rate"] = @(rate); }
    _pages[index] = page;
    return YES;
}

- (BOOL)hasSoundAtIndex:(NSUInteger)index { return index < [_pages count] && _pages[index][@"pcm"] != nil; }
- (NSData *)soundSamplesAtIndex:(NSUInteger)index { return index < [_pages count] ? _pages[index][@"pcm"] : nil; }
- (unsigned)soundRateAtIndex:(NSUInteger)index { return index < [_pages count] ? [_pages[index][@"rate"] unsignedIntValue] : 0; }

- (double)startSecondsAtIndex:(NSUInteger)index
{
    double at = 0;
    for (NSUInteger i = 0; i < index && i < [_pages count]; i++) at += [_pages[i][@"seconds"] doubleValue];
    return index < [_pages count] ? at : 0;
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

// kSLD (private): u16 slide count, then per slide a u32 of the seconds in milliseconds. kTRN (private, only when a slide has its own transition):
// u16 slide count, then per slide an s16 of transitionAtIndex:. kADV (private, only when a slide does not advance by its time): u16 slide count,
// then per slide a u16 of advanceAtIndex:. kAUD (private, only when a slide has its own audio options): u16 slide count, then per slide an
// s16 of audioAtIndex:. kTSN (private, only when a slide has its own transition sound): u16 slide count, then per slide an s16 of
// transitionSoundAtIndex:. kNAM (private, only when a slide has a name) and kTXT (only when a slide has words): u16 slide
// count, then per slide a u16 length and that many UTF-8 bytes.
- (BOOL)saveToPath:(NSString *)path
{
    if (!path || ![_pages count]) return NO;
    MHKWriter *w = MHKWriterNew();
    BOOL ok = w != NULL;
    NSMutableData *times = [NSMutableData dataWithLength:2 + [_pages count] * 4];
    uint8_t *t = [times mutableBytes];
    t[0] = (uint8_t)([_pages count] >> 8); t[1] = (uint8_t)[_pages count];
    for (NSUInteger i = 0; ok && i < [_pages count]; i++) {
        if ([self isBlankAtIndex:i]) continue;      // a blank holder: no picture, 0 seconds
        NSData *res = PageResource([_pages[i][@"image"] pointerValue]);
        ok = res && MHKWriterAdd(w, MHK_TYPE('t', 'B', 'M', 'P'), (uint16_t)(i + 1), [res bytes], [res length]) == 0;
        if (ok && _pages[i][@"pcm"]) {
            NSData *pcm = _pages[i][@"pcm"];
            size_t wavLength = 0;
            uint8_t *wav = MHKSoundEncode([pcm bytes], [pcm length] / sizeof(int16_t), [_pages[i][@"rate"] unsignedIntValue], &wavLength);
            ok = wav && MHKWriterAdd(w, MHK_TYPE('t', 'W', 'A', 'V'), (uint16_t)(i + 1), wav, wavLength) == 0;
            free(wav);
        }
        uint32_t ms = (uint32_t)([_pages[i][@"seconds"] doubleValue] * 1000 + 0.5);
        t[2 + i * 4] = (uint8_t)(ms >> 24); t[3 + i * 4] = (uint8_t)(ms >> 16); t[4 + i * 4] = (uint8_t)(ms >> 8); t[5 + i * 4] = (uint8_t)ms;
    }
    BOOL own = NO;
    NSMutableData *kinds = [NSMutableData dataWithLength:2 + [_pages count] * 2];
    uint8_t *k = [kinds mutableBytes];
    k[0] = t[0]; k[1] = t[1];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        int16_t kind = (int16_t)[self transitionAtIndex:i];
        own = own || kind != KPSlideShowsTransition;
        k[2 + i * 2] = (uint8_t)((uint16_t)kind >> 8); k[3 + i * 2] = (uint8_t)kind;
    }
    ok = ok && (!own || MHKWriterAdd(w, MHK_TYPE('k', 'T', 'R', 'N'), 1, [kinds bytes], [kinds length]) == 0);
    BOOL waits = NO;
    NSMutableData *advances = [NSMutableData dataWithLength:2 + [_pages count] * 2];
    uint8_t *v = [advances mutableBytes];
    v[0] = t[0]; v[1] = t[1];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        KPSlideAdvance advance = [self advanceAtIndex:i];
        waits = waits || advance != KPSlideAdvanceTimer;
        v[2 + i * 2] = (uint8_t)(advance >> 8); v[3 + i * 2] = (uint8_t)advance;
    }
    ok = ok && (!waits || MHKWriterAdd(w, MHK_TYPE('k', 'A', 'D', 'V'), 1, [advances bytes], [advances length]) == 0);
    BOOL ownAudio = NO;
    NSMutableData *audios = [NSMutableData dataWithLength:2 + [_pages count] * 2];
    uint8_t *u = [audios mutableBytes];
    u[0] = t[0]; u[1] = t[1];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        int16_t audio = (int16_t)[self audioAtIndex:i];
        ownAudio = ownAudio || audio != KPSlideShowsAudio;
        u[2 + i * 2] = (uint8_t)((uint16_t)audio >> 8); u[3 + i * 2] = (uint8_t)audio;
    }
    ok = ok && (!ownAudio || MHKWriterAdd(w, MHK_TYPE('k', 'A', 'U', 'D'), 1, [audios bytes], [audios length]) == 0);
    BOOL ownSound = NO;
    NSMutableData *sounds = [NSMutableData dataWithLength:2 + [_pages count] * 2];
    uint8_t *q = [sounds mutableBytes];
    q[0] = t[0]; q[1] = t[1];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        int16_t sound = (int16_t)[self transitionSoundAtIndex:i];
        ownSound = ownSound || sound != KPSlideShowsTransitionSound;
        q[2 + i * 2] = (uint8_t)((uint16_t)sound >> 8); q[3 + i * 2] = (uint8_t)sound;
    }
    ok = ok && (!ownSound || MHKWriterAdd(w, MHK_TYPE('k', 'T', 'S', 'N'), 1, [sounds bytes], [sounds length]) == 0);
    for (int kind = 0; kind < 2; kind++) {      // kNAM the names, kTXT the words
        BOOL any = NO;
        NSMutableData *strings = [NSMutableData dataWithBytes:t length:2];
        for (NSUInteger i = 0; i < [_pages count]; i++) {
            NSData *utf8 = [(kind ? [self textAtIndex:i] : [self nameAtIndex:i]) dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data];
            uint16_t n = (uint16_t)MIN([utf8 length], 0xffff);
            uint8_t len[2] = {(uint8_t)(n >> 8), (uint8_t)n};
            [strings appendBytes:len length:2];
            [strings appendBytes:[utf8 bytes] length:n];
            any = any || n;
        }
        ok = ok && (!any || MHKWriterAdd(w, kind ? MHK_TYPE('k', 'T', 'X', 'T') : MHK_TYPE('k', 'N', 'A', 'M'), 1, [strings bytes], [strings length]) == 0);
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
            if (!page && seconds == 0) continue;      // a blank holder, filled in by the next slide
            if (!image || ![show addPage:image seconds:seconds atHolder:i]) { CGImageRelease(image); show = nil; break; }
            CGImageRelease(image);
            size_t wavLength = 0;
            const uint8_t *wav = MHKArchiveResourceData(a, MHK_TYPE('t', 'W', 'A', 'V'), (uint16_t)(i + 1), &wavLength);
            int16_t *samples = NULL;
            unsigned rate = 0;
            size_t count = wav ? MHKSoundDecode(wav, wavLength, &samples, &rate) : 0;
            if (count && rate) [show setSoundSamples:samples count:count rate:rate atIndex:i];
            free(samples);
        }
        if (show && ![show count]) show = nil;
        size_t kn = 0;
        const uint8_t *k = show ? MHKArchiveResourceData(a, MHK_TYPE('k', 'T', 'R', 'N'), 1, &kn) : NULL;
        for (NSUInteger i = 0; k && i < [show count] && kn >= 2 + (i + 1) * 2; i++) [show setTransition:(int16_t)(k[2 + i * 2] << 8 | k[3 + i * 2]) atIndex:i];
        size_t vn = 0;
        const uint8_t *v = show ? MHKArchiveResourceData(a, MHK_TYPE('k', 'A', 'D', 'V'), 1, &vn) : NULL;
        for (NSUInteger i = 0; v && i < [show count] && vn >= 2 + (i + 1) * 2; i++) [show setAdvance:(KPSlideAdvance)(v[2 + i * 2] << 8 | v[3 + i * 2]) atIndex:i];
        size_t un = 0;
        const uint8_t *u = show ? MHKArchiveResourceData(a, MHK_TYPE('k', 'A', 'U', 'D'), 1, &un) : NULL;
        for (NSUInteger i = 0; u && i < [show count] && un >= 2 + (i + 1) * 2; i++) [show setAudio:(int16_t)(u[2 + i * 2] << 8 | u[3 + i * 2]) atIndex:i];
        size_t qn = 0;
        const uint8_t *q = show ? MHKArchiveResourceData(a, MHK_TYPE('k', 'T', 'S', 'N'), 1, &qn) : NULL;
        for (NSUInteger i = 0; q && i < [show count] && qn >= 2 + (i + 1) * 2; i++) [show setTransitionSound:(int16_t)(q[2 + i * 2] << 8 | q[3 + i * 2]) atIndex:i];
        for (int kind = 0; kind < 2; kind++) {      // kNAM the names, kTXT the words
            size_t nn = 0, at = 2;
            const uint8_t *strings = show ? MHKArchiveResourceData(a, kind ? MHK_TYPE('k', 'T', 'X', 'T') : MHK_TYPE('k', 'N', 'A', 'M'), 1, &nn) : NULL;
            for (NSUInteger i = 0; strings && i < [show count] && at + 2 <= nn; i++) {
                size_t n = (size_t)(strings[at] << 8 | strings[at + 1]);
                at += 2;
                if (at + n > nn) break;
                NSString *string = [[[NSString alloc] initWithBytes:strings + at length:n encoding:NSUTF8StringEncoding] autorelease];
                if (string) { if (kind) [show setText:string atIndex:i]; else [show setName:string atIndex:i]; }
                at += n;
            }
        }
    }
    MHKArchiveClose(a);
    [show forgetEdits];     // loading is not an edit
    return show;
}

// Draws a slide fitted in a w x h bitmap context on its background colour.
static void Fit(CGContextRef cx, CGImageRef image, long w, long h, CGFloat alpha)
{
    double iw = (double)CGImageGetWidth(image), ih = (double)CGImageGetHeight(image), scale = MIN(w / iw, h / ih);
    CGContextSetInterpolationQuality(cx, kCGInterpolationHigh);
    CGContextSetAlpha(cx, alpha);
    CGContextDrawImage(cx, CGRectMake((w - iw * scale) / 2, (h - ih * scale) / 2, iw * scale, ih * scale), image);
    CGContextSetAlpha(cx, 1);
}

// One frame into the QD bitmap: the slide on white; with `next` the outgoing slide is leaving over it at progress t of `kind`.
static BOOL ComposeFrame(QDPixMap *pm, long w, long h, CGImageRef image, CGImageRef next, NSInteger kind, double t)
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(pm->pixels, (size_t)w, (size_t)h, 8, (size_t)pm->rowWords * 4, space, kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    if (!cx) return NO;
    CGContextSetRGBFillColor(cx, 1, 1, 1, 1);
    CGContextFillRect(cx, CGRectMake(0, 0, w, h));
    if (!next) {
        Fit(cx, image, w, h, 1);
    } else if (kind == KPTransitionFade) {
        Fit(cx, image, w, h, 1);
        Fit(cx, next, w, h, (CGFloat)t);
    } else {
        Fit(cx, next, w, h, 1);                                                // the next slide shows where the outgoing one is cleared
        CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
        CGContextRef source = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, 0, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGContextRef result = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, 0, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(rgb);
        if (source && result) {
            CGContextSetRGBFillColor(source, 1, 1, 1, 1);
            CGContextFillRect(source, CGRectMake(0, 0, w, h));
            Fit(source, image, w, h, 1);
            KPTransitionApply((KPTransition)kind, t, CGBitmapContextGetData(source), CGBitmapContextGetData(result), w, h, CGBitmapContextGetBytesPerRow(source));
            CGImageRef over = CGBitmapContextCreateImage(result);
            CGContextDrawImage(cx, CGRectMake(0, 0, w, h), over);
            CGImageRelease(over);
        }
        if (source) CGContextRelease(source);
        if (result) CGContextRelease(result);
    }
    CGContextRelease(cx);
    return YES;
}

- (BOOL)exportMovieToPath:(NSString *)path reduced:(BOOL)reduced { return [self exportMovieToPath:path reduced:reduced transition:0 seconds:0]; }

- (BOOL)exportMovieToPath:(NSString *)path reduced:(BOOL)reduced transition:(NSInteger)transition seconds:(double)transitionSeconds
{
    if (!path || ![_pages count] || transition < 0 || transition >= KPTransitionCount) return NO;
    KPSlideShow *shown = [self slideShowWithoutBlanks];      // the blank holders are skipped
    if (shown != self) return [shown exportMovieToPath:path reduced:reduced transition:transition seconds:transitionSeconds];
    CGImageRef first = [self pageAtIndex:0];
    int w = (int)(reduced ? CGImageGetWidth(first) / 2 : CGImageGetWidth(first)) & ~1, h = (int)(reduced ? CGImageGetHeight(first) / 2 : CGImageGetHeight(first)) & ~1;
    if (w < 2 || h < 2) return NO;
    transitionSeconds = transitionSeconds <= 0 ? 0 : MAX(0.1, MIN(3, transitionSeconds));
    QDRect bounds;
    QDSetRect(&bounds, 0, 0, (int16_t)w, (int16_t)h);
    QDGWorld *world = QDNewGWorld(&bounds);
    QDMovieWriter *writer = world ? QDMovieWriterNew([path fileSystemRepresentation], w, h) : NULL;
    BOOL ok = writer != NULL;
    NSString *soundFile = ok ? [self writeSoundTrackFile] : nil;
    if (soundFile && QDMovieWriterSetSoundFile(writer, [soundFile fileSystemRepresentation]) != QDMovieNoErr) soundFile = nil;
    for (NSUInteger i = 0; ok && i < [_pages count]; i++) {
        CGImageRef image = [_pages[i][@"image"] pointerValue];
        CGImageRef next = i + 1 < [_pages count] ? [_pages[i + 1][@"image"] pointerValue] : NULL;
        double seconds = [_pages[i][@"seconds"] doubleValue];
        NSInteger kind = transition, own = next ? [self transitionAtIndex:i + 1] : KPSlideShowsTransition;      // the next slide's own transition, else the show's
        double length = transitionSeconds;
        if (own == KPSlideRandomTransition) own = (NSInteger)arc4random_uniform(KPTransitionCount);
        if (own == KPSlideNoTransition) length = 0;
        else if (own >= 0) { kind = own; length = transitionSeconds > 0 ? transitionSeconds : own == KPTransitionFade ? 0.4 : 1.0; }
        double span = next ? MIN(length, seconds - 0.05) : 0;         // the transition frames come out of the slide's own time
        int steps = span >= 0.1 ? (int)(span * 12 + 0.5) : 0;
        int32_t holdTicks = (int32_t)((seconds - (steps ? steps / 12.0 : 0)) * 600 + 0.5);
        ok = ComposeFrame(QDGetGWorldPixMap(world), w, h, image, NULL, 0, 0) && QDMovieWriterAddFrame(writer, world, MAX(holdTicks, 1)) == QDMovieNoErr;
        for (int k = 0; ok && k < steps; k++)
            ok = ComposeFrame(QDGetGWorldPixMap(world), w, h, image, next, kind, (k + 1.0) / (steps + 1.0)) && QDMovieWriterAddFrame(writer, world, 50) == QDMovieNoErr;
    }
    if (writer) ok = (QDMovieWriterFinish(writer) == QDMovieNoErr) && ok;
    if (soundFile) [[NSFileManager defaultManager] removeItemAtPath:soundFile error:nil];
    if (world) QDDisposeGWorld(world);
    if (!ok) [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    return ok;
}

// The slides' sounds on one 44100 Hz mono timeline, each starting at its slide's start time (resampled linearly, overlaps summed and
// clipped), written to a temporary WAV; nil when no slide has a sound.
- (NSString *)writeSoundTrackFile
{
    const unsigned rate = 44100;
    size_t total = 0;
    BOOL any = NO;
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        if (!_pages[i][@"pcm"]) continue;
        any = YES;
        size_t n = [_pages[i][@"pcm"] length] / sizeof(int16_t);
        size_t end = (size_t)([self startSecondsAtIndex:i] * rate) + (size_t)((double)n * rate / [_pages[i][@"rate"] unsignedIntValue]);
        if (end > total) total = end;
    }
    if (!any || !total) return nil;
    NSMutableData *mix = [NSMutableData dataWithLength:total * sizeof(int16_t)];
    int16_t *m = [mix mutableBytes];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        if (!_pages[i][@"pcm"]) continue;
        const int16_t *in = [_pages[i][@"pcm"] bytes];
        size_t n = [_pages[i][@"pcm"] length] / sizeof(int16_t);
        double step = (double)[_pages[i][@"rate"] unsignedIntValue] / rate;
        size_t start = (size_t)([self startSecondsAtIndex:i] * rate);
        for (size_t k = 0; start + k < total; k++) {
            double at = (double)k * step;
            size_t j = (size_t)at;
            if (j >= n) break;
            double frac = at - (double)j, a = in[j], b = j + 1 < n ? in[j + 1] : in[j];
            int v = m[start + k] + (int)lrint(a + (b - a) * frac);
            m[start + k] = (int16_t)MAX(-32768, MIN(32767, v));
        }
    }
    NSString *file = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"kp3d_show_sound_%d.wav", (int)getpid()]];
    NSError *error = nil;
    AVAudioFormat *fmt = [[[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatInt16 sampleRate:rate channels:1 interleaved:YES] autorelease];
    AVAudioFile *out = [[AVAudioFile alloc] initForWriting:[NSURL fileURLWithPath:file] settings:fmt.settings commonFormat:AVAudioPCMFormatInt16 interleaved:YES error:&error];
    AVAudioPCMBuffer *buffer = [[[AVAudioPCMBuffer alloc] initWithPCMFormat:fmt frameCapacity:(AVAudioFrameCount)total] autorelease];
    BOOL ok = out && buffer;
    if (ok) {
        buffer.frameLength = (AVAudioFrameCount)total;
        memcpy(buffer.int16ChannelData[0], m, total * sizeof(int16_t));
        ok = [out writeFromBuffer:buffer error:&error];
    }
    [out release];   // closed and complete before the writer reads it
    return ok ? file : nil;
}

// Registry form (see the header). The format version is compatibility 1 in the high half, modification 1 in the low half.
- (BOOL)saveRegistryToPath:(NSString *)path transitionName:(NSString *)transition
{
    if (![_pages count]) return NO;
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *folderName = [[[path lastPathComponent] stringByDeletingPathExtension] stringByAppendingString:@" Pages"];
    NSString *folder = [[path stringByDeletingLastPathComponent] stringByAppendingPathComponent:folderName];
    if (![fm createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:NULL]) return NO;
    NSXMLElement *root = [NSXMLElement elementWithName:@"document"];
    [root addChild:[NSXMLElement elementWithName:@"formatVersion" stringValue:[NSString stringWithFormat:@"%d", (1 << 16) | 1]]];
    [root addChild:[NSXMLElement elementWithName:@"libraryVersion" stringValue:[NSString stringWithFormat:@"%d", (1 << 16) | 1]]];
    [root addChild:[NSXMLElement elementWithName:@"creator" stringValue:@"Kid Pix 3D"]];
    NSXMLElement *slides = [NSXMLElement elementWithName:@"slides"];
    for (NSUInteger i = 0; i < [_pages count]; i++) {
        if ([self isBlankAtIndex:i]) continue;      // a blank holder has no page: the index of the next says where it is
        NSString *name = [NSString stringWithFormat:@"Slide %lu.png", (unsigned long)i + 1];
        NSMutableData *png = [NSMutableData data];
        CGImageDestinationRef dest = CGImageDestinationCreateWithData((CFMutableDataRef)png, CFSTR("public.png"), 1, NULL);
        if (!dest) return NO;
        CGImageDestinationAddImage(dest, [self pageAtIndex:i], NULL);
        BOOL ok = CGImageDestinationFinalize(dest);
        CFRelease(dest);
        if (!ok || ![png writeToFile:[folder stringByAppendingPathComponent:name] atomically:YES]) return NO;
        NSXMLElement *page = [NSXMLElement elementWithName:@"page"];
        [page addChild:[NSXMLElement elementWithName:@"index" stringValue:[NSString stringWithFormat:@"%lu", (unsigned long)i]]];
        [page addChild:[NSXMLElement elementWithName:@"name" stringValue:[self nameAtIndex:i] ?: [NSString stringWithFormat:@"Slide %lu", (unsigned long)i + 1]]];
        [page addChild:[NSXMLElement elementWithName:@"documentName" stringValue:[folderName stringByAppendingPathComponent:name]]];
        NSInteger own = [self transitionAtIndex:i];      // a slide's own transition by its name, else the show's
        [page addChild:[NSXMLElement elementWithName:@"transitionName" stringValue:own >= 0 ? KPTransitionName((KPTransition)own) : transition ?: @""]];
        [page addChild:[NSXMLElement elementWithName:@"advanceType" stringValue:@"timer"]];
        [page addChild:[NSXMLElement elementWithName:@"advanceTime" stringValue:[NSString stringWithFormat:@"%g", [self secondsAtIndex:i]]]];
        [slides addChild:page];
    }
    [root addChild:slides];
    [root addChild:[NSXMLElement elementWithName:@"currentSlideDocumentName" stringValue:[folderName stringByAppendingPathComponent:@"Slide 1.png"]]];
    NSXMLElement *options = [NSXMLElement elementWithName:@"defaultOptions"];
    [options addChild:[NSXMLElement elementWithName:@"transitionName" stringValue:transition ?: @""]];
    [root addChild:options];
    NSXMLDocument *doc = [[[NSXMLDocument alloc] initWithRootElement:root] autorelease];
    [doc setCharacterEncoding:@"UTF-8"];
    return [[doc XMLDataWithOptions:NSXMLNodePrettyPrint] writeToFile:path atomically:YES];
}

+ (KPSlideShow *)slideShowFromRegistryAtPath:(NSString *)path transitionName:(NSString **)transition
{
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSXMLDocument *doc = data ? [[[NSXMLDocument alloc] initWithData:data options:0 error:NULL] autorelease] : nil;
    NSXMLElement *root = [doc rootElement];
    if (!root || ![[root name] isEqualToString:@"document"]) return nil;
    NSArray *slides = [root elementsForName:@"slides"];
    if (![slides count]) return nil;
    NSString *dir = [path stringByDeletingLastPathComponent];
    KPSlideShow *show = [[[KPSlideShow alloc] init] autorelease];
    NSString *first = nil;      // the first page's transition, taken as the show's
    BOOL seen = NO;
    for (NSXMLElement *page in [[slides objectAtIndex:0] elementsForName:@"page"]) {
        NSArray *names = [page elementsForName:@"documentName"], *times = [page elementsForName:@"advanceTime"];
        if (![names count]) return nil;
        NSString *file = [dir stringByAppendingPathComponent:[[names objectAtIndex:0] stringValue]];
        CGImageSourceRef source = CGImageSourceCreateWithURL((CFURLRef)[NSURL fileURLWithPath:file], NULL);
        CGImageRef image = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
        if (source) CFRelease(source);
        double seconds = [times count] ? [[[times objectAtIndex:0] stringValue] doubleValue] : 3;
        NSArray *indexes = [page elementsForName:@"index"];
        NSInteger holder = [indexes count] ? [[[indexes objectAtIndex:0] stringValue] integerValue] : -1;
        if (holder < (NSInteger)[show count]) holder = (NSInteger)[show count];      // no index, or one out of order: after the last
        BOOL ok = image && [show addPage:image seconds:seconds atHolder:(NSUInteger)holder];
        CGImageRelease(image);
        if (!ok) return nil;
        NSArray *titles = [page elementsForName:@"name"];
        NSString *name = [titles count] ? [[titles objectAtIndex:0] stringValue] : nil;
        if ([name length] && ![name isEqualToString:[NSString stringWithFormat:@"Slide %lu", (unsigned long)[show count]]]) [show setName:name atIndex:[show count] - 1];      // "Slide n" is what an unnamed slide is written as
        NSArray *t = [page elementsForName:@"transitionName"];
        NSString *named = [t count] && [[[t objectAtIndex:0] stringValue] length] ? [[t objectAtIndex:0] stringValue] : nil;
        if (!seen) { first = named; seen = YES; }
        else if (named && ![named isEqualToString:first])      // a page whose transition is not the first's has its own
            for (NSInteger k = 0; k < KPTransitionCount; k++) if ([KPTransitionName((KPTransition)k) isEqualToString:named]) [show setTransition:k atIndex:[show count] - 1];
    }
    if (transition) *transition = first;
    [show forgetEdits];
    return [show count] ? show : nil;
}

@end
