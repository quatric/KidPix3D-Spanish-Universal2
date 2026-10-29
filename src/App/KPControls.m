#import "KPControls.h"

@implementation KPLimitedStringFormatter
@synthesize maxLength, trimmingCharacterSet, soundAlertAllowed;

- (NSString *)formattedStringForString:(NSString *)s
{
    if (!maxLength) return s;
    NSString *t = trimmingCharacterSet ? [s stringByTrimmingCharactersInSet:trimmingCharacterSet] : s;
    if (t.length > maxLength) {
        t = [t substringToIndex:maxLength];
        if (trimmingCharacterSet) t = [t stringByTrimmingCharactersInSet:trimmingCharacterSet];
        return t;
    }
    return s;
}

- (NSString *)stringForObjectValue:(id)o { return [o isKindOfClass:[NSString class]] ? [self formattedStringForString:o] : @""; }
- (BOOL)getObjectValue:(id *)o forString:(NSString *)s errorDescription:(NSString **)e { *o = s; return YES; }

- (BOOL)isPartialStringValid:(NSString **)partial proposedSelectedRange:(NSRange *)r originalString:(NSString *)orig originalSelectedRange:(NSRange)origR errorDescription:(NSString **)e
{
    if (maxLength) {
        NSString *t = trimmingCharacterSet ? [*partial stringByTrimmingCharactersInSet:trimmingCharacterSet] : *partial;
        if (t.length > maxLength) {
            if (soundAlertAllowed) NSBeep();
            if (e) *e = nil;
            return NO;
        }
    }
    return YES;
}

- (void)dealloc { [trimmingCharacterSet release]; [super dealloc]; }
@end

@implementation KPNumberTextFormatter
@synthesize maxLength, precision;

+ (instancetype)formatterWithMaxLength:(NSUInteger)m precision:(NSUInteger)p
{
    KPNumberTextFormatter *f = [[[self alloc] init] autorelease];
    f.maxLength = m;
    f.precision = p;
    return f;
}

- (instancetype)init
{
    if ((self = [super init])) {
        self.numberStyle = NSNumberFormatterDecimalStyle;
        self.allowsFloats = YES;
        self.localizesFormat = YES;
    }
    return self;
}

- (BOOL)isTypingValid:(NSString *)s errorDescription:(NSString **)error
{
    NSString *sep = [[NSLocale currentLocale] objectForKey:NSLocaleDecimalSeparator] ?: @".";
    if (maxLength && s.length > maxLength) { if (error) *error = @"Too large"; return NO; }
    NSCharacterSet *ok = [NSCharacterSet characterSetWithCharactersInString:[@"0123456789" stringByAppendingString:sep]];
    NSUInteger dots = 0, decimals = 0;
    for (NSUInteger i = 0; i < s.length; i++) {
        NSString *c = [s substringWithRange:NSMakeRange(i, 1)];
        if (![ok characterIsMember:[c characterAtIndex:0]]) { if (error) *error = @"Not a number"; return NO; }
        if ([c isEqualToString:sep]) dots++; else if (dots) decimals++;
    }
    if (dots > 1) { if (error) *error = @"Double dots"; return NO; }
    if (decimals > precision) { if (error) *error = @"Too many decimals"; return NO; }
    return YES;
}

- (BOOL)isPartialStringValid:(NSString *)partial newEditingString:(NSString **)newString errorDescription:(NSString **)error
{
    if (![super isPartialStringValid:partial newEditingString:newString errorDescription:error]) return NO;
    if (![self isTypingValid:partial errorDescription:error]) { NSBeep(); return NO; }
    return YES;
}
@end

@implementation KPLinkButton
- (void)resetCursorRects { [self addCursorRect:self.visibleRect cursor:[NSCursor pointingHandCursor]]; }
@end

@implementation KPProgressIndicator {
    NSTimer *_timer;
    NSImage *_image;
    NSUInteger _shift, _count;
}

- (NSImage *)image { return _image; }

- (void)setImage:(NSImage *)image
{
    [_image release];
    _image = [image retain];
    _count = image && image.size.width > 0 ? (NSUInteger)(image.size.height / image.size.width) : 0;
    _shift = 0;
}

- (NSUInteger)frameCount { return _count; }
- (NSUInteger)currentFrame { return _shift; }
- (BOOL)isRunning { return _timer != nil; }

- (void)start
{
    if (_timer) return;
    _timer = [[NSTimer scheduledTimerWithTimeInterval:0.04 target:self selector:@selector(onTimerChange:) userInfo:nil repeats:YES] retain];
}

- (void)stop
{
    [_timer invalidate];
    [_timer release];
    _timer = nil;
    [self display];
}

- (void)advance { _shift = (_shift + 1 < _count) ? _shift + 1 : 0; }
- (void)onTimerChange:(NSTimer *)t { [self advance]; [self setNeedsDisplay:YES]; }

- (void)drawRect:(NSRect)r
{
    if (!_timer || !_image || !_count) return;
    CGFloat h = _image.size.width;
    [_image drawInRect:self.bounds fromRect:NSMakeRect(0, _image.size.height - h * (_shift + 1), h, h)
             operation:NSCompositingOperationSourceOver fraction:1];
}

- (void)dealloc { [_timer invalidate]; [_timer release]; [_image release]; [super dealloc]; }
@end

@implementation KPXMLBufferWriter {
    NSMutableString *_out;
    NSMutableArray *_open;
    BOOL _tagOpen, _hasChildren;
}

static NSString *Esc(NSString *s, BOOL attr)
{
    NSMutableString *m = [NSMutableString stringWithString:s];
    [m replaceOccurrencesOfString:@"&" withString:@"&amp;" options:0 range:NSMakeRange(0, m.length)];
    [m replaceOccurrencesOfString:@"<" withString:@"&lt;" options:0 range:NSMakeRange(0, m.length)];
    [m replaceOccurrencesOfString:@">" withString:@"&gt;" options:0 range:NSMakeRange(0, m.length)];
    if (attr) [m replaceOccurrencesOfString:@"\"" withString:@"&quot;" options:0 range:NSMakeRange(0, m.length)];
    return m;
}

- (void)startWriting
{
    [_out release]; [_open release];
    _out = [[NSMutableString alloc] initWithString:@"<?xml version=\"1.0\"?>\n"];
    _open = [[NSMutableArray alloc] init];
    _tagOpen = NO;
}

- (void)finishTag { if (_tagOpen) { [_out appendString:@">"]; _tagOpen = NO; } }

- (void)startElementWithName:(NSString *)name
{
    [self finishTag];
    if ([_open count]) [_out appendString:@"\n"];
    for (NSUInteger i = 0; i < [_open count]; i++) [_out appendString:@" "];
    [_out appendFormat:@"<%@", name];
    [_open addObject:name];
    _tagOpen = YES;
    _hasChildren = NO;
}

- (void)addAttributeWithName:(NSString *)n content:(NSString *)c
{
    if (!_tagOpen) [NSException raise:@"XMLWriterException" format:@"attribute outside a start tag"];
    [_out appendFormat:@" %@=\"%@\"", n, Esc(c, YES)];
}

- (void)addText:(NSString *)t { [self finishTag]; [_out appendString:Esc(t, NO)]; _hasChildren = NO; }

- (void)closeElement
{
    NSString *name = [_open lastObject];
    if (!name) [NSException raise:@"XMLWriterException" format:@"no element to close"];
    [_open removeLastObject];
    if (_tagOpen) { [_out appendString:@"/>"]; _tagOpen = NO; }
    else {
        if (_hasChildren) { [_out appendString:@"\n"]; for (NSUInteger i = 0; i < [_open count]; i++) [_out appendString:@" "]; }
        [_out appendFormat:@"</%@>", name];
    }
    _hasChildren = YES;
}

- (void)addElementWithName:(NSString *)n stringValue:(NSString *)v
{
    if (!v) return;
    [self startElementWithName:n];
    [self addText:v];
    [self closeElement];
    _hasChildren = YES;
}

- (void)addElementWithName:(NSString *)n intValue:(int)v { [self addElementWithName:n stringValue:[NSString stringWithFormat:@"%d", v]]; }
- (void)addElementWithName:(NSString *)n unsignedIntValue:(unsigned)v { [self addElementWithName:n stringValue:[NSString stringWithFormat:@"%u", v]]; }
- (void)addElementWithName:(NSString *)n boolValue:(BOOL)v { [self addElementWithName:n stringValue:[NSString stringWithFormat:@"%d", (int)v]]; }
- (void)addElementWithName:(NSString *)n doubleValue:(double)v { [self addElementWithName:n stringValue:[NSString stringWithFormat:@"%f", v]]; }
- (void)addVersionWithName:(NSString *)n compatibility:(unsigned short)c modification:(unsigned short)m
{
    [self addElementWithName:n unsignedIntValue:((unsigned)c << 16) | m];
}

- (NSData *)endWriting
{
    if (!_out) return nil;
    while ([_open count]) [self closeElement];
    [_out appendString:@"\n"];
    NSData *d = [_out dataUsingEncoding:NSUTF8StringEncoding];
    return d;
}

- (void)dealloc { [_out release]; [_open release]; [super dealloc]; }
@end
