#import "KPFontImageConsumer.h"

@implementation KPFontImageConsumer {
    id<KPFontImageConsumerDelegate> _delegate;
    NSMutableDictionary *_cache;
    NSMutableArray *_fonts;
    NSLock *_lock;
    NSCondition *_done;
    BOOL _inProgress, _succeeded;
}

- (instancetype)initWithDelegate:(id<KPFontImageConsumerDelegate>)delegate fontsCache:(NSMutableDictionary *)cache fontsDescriptions:(NSArray *)descriptions
{
    if ((self = [super init])) {
        _delegate = delegate;
        _cache = [cache retain];
        _fonts = [descriptions mutableCopy];
        _done = [[NSCondition alloc] init];
    }
    return self;
}

- (void)addFontDescription:(NSString *)name { [_done lock]; [_fonts addObject:name]; [_done unlock]; }
- (void)setFontDelegate:(id<KPFontImageConsumerDelegate>)d { _delegate = d; }
- (BOOL)isInProgress { [_done lock]; BOOL b = _inProgress; [_done unlock]; return b; }
- (BOOL)isFillSucceeded { [_done lock]; BOOL b = _succeeded; [_done unlock]; return b; }

- (void)run
{
    [_done lock];
    if (_inProgress) { [_done unlock]; return; }
    _inProgress = YES;
    _succeeded = NO;
    NSArray *list = [[_fonts copy] autorelease];
    [_done unlock];
    [self retain];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ [self runInBackground:list]; [self release]; });
}

// processFontsFromList: draws what is not cached yet; a font that cannot be created is reported as corrupted.
- (BOOL)processFontsFromList:(NSArray *)list
{
    BOOL all = YES;
    for (NSString *name in list) {
        if (_cache[name]) continue;
        NSFont *font = [NSFont fontWithName:name size:14];
        if (!font) {
            all = NO;
            if ([_delegate respondsToSelector:@selector(corruptedFontWithName:)]) [_delegate corruptedFontWithName:name];
            continue;
        }
        NSDictionary *a = @{NSFontAttributeName: font, NSForegroundColorAttributeName: [NSColor blackColor]};
        NSSize s = [name sizeWithAttributes:a];
        NSImage *img = [[[NSImage alloc] initWithSize:NSMakeSize(ceil(s.width) + 2, ceil(s.height) + 2)] autorelease];
        [img lockFocus];
        [name drawAtPoint:NSMakePoint(1, 1) withAttributes:a];
        [img unlockFocus];
        @synchronized (_cache) { _cache[name] = img; }
    }
    return all;
}

- (void)runInBackground:(NSArray *)list
{
    BOOL ok = [self processFontsFromList:list];
    if (ok && [_delegate respondsToSelector:@selector(providingDidSucceeded:)]) [_delegate providingDidSucceeded:self];   // before waiters wake
    [_done lock];
    _succeeded = ok;
    _inProgress = NO;
    [_done broadcast];
    [_done unlock];
}

- (BOOL)waitForSuccess
{
    [_done lock];
    while (_inProgress) [_done wait];
    BOOL ok = _succeeded;
    [_done unlock];
    return ok;
}

- (void)dealloc { [_cache release]; [_fonts release]; [_done release]; [super dealloc]; }
@end
