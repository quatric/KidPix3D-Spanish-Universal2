#import "SMKFoundation.h"

// Key under which the OS status code is stored in an exception's user info.
static NSString *const EXOSStatusErrorKey = @"EXOSStatusError";

static NSRecursiveLock *EXQuickTimeGlobalLock = nil;

@implementation EXBundleID

+ (NSBundle *)bundle
{
    return [NSBundle bundleForClass:self];
}

+ (NSDictionary *)infoDictionary
{
    return [[self bundle] infoDictionary];
}

+ (FourCharCode)signature
{
    return [[[self infoDictionary] objectForKey:@"CFBundleSignature"] fourCharCode];
}

+ (NSString *)identifier
{
    return [[self bundle] bundleIdentifier];
}

+ (NSDictionary *)dictionaryNamed:(NSString *)aName
{
    return [NSDictionary dictionaryNamed:aName inBundle:[self bundle]];
}

+ (NSString *)localizedString:(NSString *)aString
{
    return [[self bundle] localizedStringForKey:aString value:@"" table:nil];
}

+ (NSString *)localizedString:(NSString *)aString fromTable:(NSString *)aTable
{
    return [[self bundle] localizedStringForKey:aString value:@"" table:aTable];
}

@end

@implementation EXQuickTime

+ (void)initialize
{
    EXQuickTimeGlobalLock = [NSRecursiveLock new];
}

+ (NSRecursiveLock *)globalQTLock
{
    return EXQuickTimeGlobalLock;
}

@end

@implementation NSException (EXOSStatusError)

+ (void)raiseError:(long)aError name:(NSString *)aName format:(NSString *)aFormat
{
    NSDictionary *info = [NSDictionary dictionaryWithObject:[NSNumber numberWithLong:aError] forKey:EXOSStatusErrorKey];
    [[self exceptionWithName:aName reason:aFormat userInfo:info] raise];
}

+ (void)raiseError:(long)aError name:(NSString *)aName format:(NSString *)aFormat arguments:(va_list)aArgs
{
    NSDictionary *info = [NSDictionary dictionaryWithObject:[NSNumber numberWithLong:aError] forKey:EXOSStatusErrorKey];
    [[self exceptionWithName:aName reason:aFormat userInfo:info] raise];
}

- (long)statusError
{
    return [[[self userInfo] objectForKey:EXOSStatusErrorKey] longValue];
}

@end

@implementation NSString (EXMacTypes)

+ (NSString *)stringWithFourCharCode:(FourCharCode)aCode
{
    char bytes[5];
    // An OSType reads as characters from its most significant byte down.
    uint32_t big = CFSwapInt32HostToBig(aCode);
    memcpy(bytes, &big, 4);
    bytes[4] = 0;
    return [NSString stringWithCString:bytes encoding:NSMacOSRomanStringEncoding];
}

+ (NSString *)stringWithPascalString:(const unsigned char *)aString
{
    return [[[NSString alloc] initWithPascalString:aString] autorelease];
}

- (id)initWithPascalString:(const unsigned char *)aString
{
    if (!aString)
        return [self init];
    return [self initWithBytes:aString + 1 length:aString[0] encoding:NSMacOSRomanStringEncoding];
}

// Four characters, or six with a character on either side (such as 'abcd'
// in quotes), give the four-character code, first character most significant.
- (FourCharCode)fourCharCode
{
    const char *bytes = [self UTF8String];
    uint32_t big = 0;
    if ([self length] == 6)
        memcpy(&big, bytes + 1, 4);
    else if ([self length] == 4)
        memcpy(&big, bytes, 4);
    return CFSwapInt32BigToHost(big);
}

@end

@implementation NSMutableString (EXReplacement)

- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace
{
    return [self replaceString:aFind withString:aReplace searchOptions:0];
}

- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch
{
    return [self replaceString:aFind withString:aReplace searchOptions:aSearch replaceOptions:0];
}

- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace replaceOptions:(int)aReplaceOptions
{
    return [self replaceString:aFind withString:aReplace searchOptions:0 replaceOptions:aReplaceOptions];
}

- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions
{
    return [self replaceString:aFind withString:aReplace searchOptions:aSearch replaceOptions:aReplaceOptions range:NSMakeRange(0, [self length])];
}

- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions range:(NSRange)aRange
{
    return [self replaceString:aFind withString:aReplace searchOptions:aSearch replaceOptions:aReplaceOptions range:aRange delimiterCharacters:nil wordCharacters:nil];
}

// Replace options: 1 repeats until no match is left; 2 and 4 require the
// match to start and to end on a word boundary (6 both); 8 requires a
// delimiter or the string edge on both sides; 16 restarts the search at the
// beginning of the range after each replacement. A word boundary is a
// delimiter character, or, when wordCharacters is given, a character outside
// that set. The original's boundary tests for the 2 and 4 cases are
// reconstructed from decompiled code that is not fully regular, so edge cases
// there follow the stated intent rather than every branch.
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions range:(NSRange)aRange delimiterCharacters:(NSCharacterSet *)aDelimiters wordCharacters:(NSCharacterSet *)aWordCharacters
{
    NSInteger delta = (NSInteger)[aReplace length] - (NSInteger)[aFind length];
    if (!aDelimiters)
        aDelimiters = [NSCharacterSet whitespaceCharacterSet];
    NSRange range = aRange;
    BOOL replaced = NO;
    for (;;) {
        NSRange found = [self rangeOfString:aFind options:aSearch range:range];
        if (!found.length)
            return replaced;
        BOOL accept = YES;
        if (aReplaceOptions) {
            NSUInteger end = NSMaxRange(found);
            BOOL startOK = found.location == 0 || [self _exIsBoundaryBefore:found.location delimiters:aDelimiters words:aWordCharacters];
            BOOL endOK = end >= [self length] || [self _exIsBoundaryAt:end delimiters:aDelimiters words:aWordCharacters];
            if (aReplaceOptions & 8)
                accept = startOK && endOK;
            else if ((aReplaceOptions & 6) == 6)
                accept = startOK && endOK;
            else if (aReplaceOptions & 2)
                accept = startOK;
            else if (aReplaceOptions & 4)
                accept = endOK;
        }
        if (accept) {
            [self replaceCharactersInRange:found withString:aReplace];
            range.length = (NSUInteger)((NSInteger)range.length + delta);
            replaced = YES;
            if (aReplaceOptions & 16) {
                range = NSMakeRange(aRange.location, range.length);
            } else if (!(aReplaceOptions & 1)) {
                return YES;
            }
            if (!(aReplaceOptions & 16) && !(aSearch & NSBackwardsSearch)) {
                NSUInteger next = found.location + [aReplace length];
                range = NSMakeRange(next, NSMaxRange(aRange) + delta - next);
            }
        } else if (!(aSearch & NSBackwardsSearch)) {
            NSUInteger next = NSMaxRange(found);
            range = NSMakeRange(next, NSMaxRange(range) - next);
        } else {
            range.length = found.location - range.location;
        }
        if (!(aReplaceOptions & 1))
            return replaced;
    }
}

- (BOOL)_exIsBoundaryBefore:(NSUInteger)aIndex delimiters:(NSCharacterSet *)aDelimiters words:(NSCharacterSet *)aWords
{
    unichar c = [self characterAtIndex:aIndex - 1];
    return aWords ? ![aWords characterIsMember:c] : [aDelimiters characterIsMember:c];
}

- (BOOL)_exIsBoundaryAt:(NSUInteger)aIndex delimiters:(NSCharacterSet *)aDelimiters words:(NSCharacterSet *)aWords
{
    unichar c = [self characterAtIndex:aIndex];
    return aWords ? ![aWords characterIsMember:c] : [aDelimiters characterIsMember:c];
}

@end

@implementation NSString (EXSeparation)

- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet
{
    return [self componentsSeparatedByCharacterFromSet:aSet options:0];
}

- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions
{
    return [self componentsSeparatedByCharacterFromSet:aSet options:aOptions range:NSMakeRange(0, [self length])];
}

// Splits the range at every character in the set, keeping empty pieces. With
// a backwards search the pieces come out last first.
- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions range:(NSRange)aRange
{
    NSMutableArray *pieces = [[NSMutableArray alloc] init];
    NSRange rest = aRange;
    for (;;) {
        NSRange hit = [self rangeOfCharacterFromSet:aSet options:aOptions range:rest];
        NSRange piece;
        if (!hit.length) {
            piece = rest;
        } else if (aOptions & NSBackwardsSearch) {
            piece = NSMakeRange(NSMaxRange(hit), NSMaxRange(rest) - NSMaxRange(hit));
            rest.length = hit.location - rest.location;
        } else {
            piece = NSMakeRange(rest.location, hit.location - rest.location);
            rest = NSMakeRange(NSMaxRange(hit), NSMaxRange(rest) - NSMaxRange(hit));
        }
        [pieces addObject:[self substringWithRange:piece]];
        if (!hit.length) {
            NSArray *result = [NSArray arrayWithArray:pieces];
            [pieces release];
            return result;
        }
    }
}

@end

@implementation NSMutableString (EXMutableStringExtensions)

- (void)clear
{
    [self deleteCharactersInRange:NSMakeRange(0, [self length])];
}

@end

@implementation NSString (EXUniqueFilename)

// Appends or bumps a trailing "-<n>" on the base name until no file by that
// name exists.
+ (NSString *)createUniqueFilename:(NSString *)aPath extension:(NSString *)aExtension
{
    NSString *path = aPath;
    if ([aExtension length])
        path = [aPath stringByAppendingPathExtension:aExtension];
    if (![[NSFileManager defaultManager] fileExistsAtPath:path])
        return path;
    NSString *name = [aPath lastPathComponent];
    NSArray *parts = [name componentsSeparatedByString:@"-"];
    NSString *last = [parts lastObject];
    int number = [last intValue];
    if ([parts count] < 2 || number == 0) {
        number = 1;
    } else {
        name = [name substringToIndex:[name length] - 1 - [last length]];
        number++;
    }
    NSString *next = [name stringByAppendingFormat:@"-%i", number];
    return [self createUniqueFilename:[[aPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:next] extension:aExtension];
}

@end

@implementation NSString (EXSearching)

- (BOOL)containsString:(NSString *)aString
{
    return [self rangeOfString:aString].location != NSNotFound;
}

- (NSUInteger)indexOfCharacter:(unichar)aCharacter
{
    return [self locationOfString:[NSString stringWithCharacters:&aCharacter length:1]];
}

- (NSUInteger)locationOfString:(NSString *)aString
{
    return [self rangeOfString:aString].location;
}

- (NSUInteger)locationOfString:(NSString *)aString options:(NSUInteger)aOptions
{
    return [self rangeOfString:aString options:aOptions].location;
}

- (NSUInteger)countOfString:(NSString *)aString
{
    return [self countOfString:aString options:0];
}

// Counts non-overlapping occurrences, stepping past each match.
- (NSUInteger)countOfString:(NSString *)aString options:(NSUInteger)aOptions
{
    NSUInteger length = [self length];
    NSUInteger position = 0;
    NSUInteger count = 0;
    while (position < length) {
        NSRange hit = [self rangeOfString:aString options:aOptions range:NSMakeRange(position, length - position)];
        if (!hit.length)
            break;
        count++;
        position = NSMaxRange(hit);
    }
    return count;
}

- (NSUInteger)countOfCharacterFromSet:(NSCharacterSet *)aSet
{
    return [self countOfCharacterFromSet:aSet options:0];
}

- (NSUInteger)countOfCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions
{
    NSUInteger length = [self length];
    NSUInteger position = 0;
    NSUInteger count = 0;
    while (position < length) {
        NSRange hit = [self rangeOfCharacterFromSet:aSet options:aOptions range:NSMakeRange(position, length - position)];
        if (!hit.length)
            break;
        count++;
        position = NSMaxRange(hit);
    }
    return count;
}

- (NSString *)stringByTrimmingWhitespaceCharacters
{
    return [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

// Fallback for systems without -stringByTrimmingCharactersInSet:.
- (NSString *)_pumaStringByTrimmingCharactersInSet:(NSCharacterSet *)aSet
{
    NSUInteger start = 0;
    NSUInteger end = [self length];
    while (start < end && [aSet characterIsMember:[self characterAtIndex:start]])
        start++;
    while (end > start && [aSet characterIsMember:[self characterAtIndex:end - 1]])
        end--;
    return [self substringWithRange:NSMakeRange(start, end - start)];
}

@end

@implementation NSString (BOOLValue)

+ (NSString *)stringWithInt:(int)aValue
{
    return [self stringWithFormat:@"%d", aValue];
}

// Yes for "YES" or "TRUE" in any case, or any non-zero number.
- (BOOL)boolValue
{
    if ([self compare:@"YES" options:NSCaseInsensitiveSearch] != NSOrderedSame
        && [self compare:@"TRUE" options:NSCaseInsensitiveSearch] != NSOrderedSame
        && [self intValue] == 0)
        return NO;
    return YES;
}

- (char)charValue
{
    return [self boolValue];
}

@end

@implementation NSString (EXCharacters)

+ (NSString *)newlineString
{
    unichar newline = '\n';
    return [self stringWithCharacters:&newline length:1];
}

@end

@implementation NSMutableDictionary (EXMutableDictionary)

- (void)setPoint:(NSPoint)aPoint forKey:(id)aKey
{
    [self setObject:[NSValue valueWithPoint:aPoint] forKey:aKey];
}

- (void)setSize:(NSSize)aSize forKey:(id)aKey
{
    [self setObject:[NSValue valueWithSize:aSize] forKey:aKey];
}

- (void)setRect:(NSRect)aRect forKey:(id)aKey
{
    [self setObject:[NSValue valueWithRect:aRect] forKey:aKey];
}

- (void)setRange:(NSRange)aRange forKey:(id)aKey
{
    [self setObject:[NSValue valueWithRange:aRange] forKey:aKey];
}

- (void)setLongLong:(long long)aValue forKey:(id)aKey
{
    [self setObject:[NSNumber numberWithLongLong:aValue] forKey:aKey];
}

- (void)setInt:(int)aValue forKey:(id)aKey
{
    [self setObject:[NSNumber numberWithInt:aValue] forKey:aKey];
}

- (void)setBool:(BOOL)aValue forKey:(id)aKey
{
    [self setObject:[NSNumber numberWithBool:aValue] forKey:aKey];
}

- (void)setDouble:(double)aValue forKey:(id)aKey
{
    [self setObject:[NSNumber numberWithDouble:aValue] forKey:aKey];
}

- (void)setFloat:(float)aValue forKey:(id)aKey
{
    [self setObject:[NSNumber numberWithFloat:aValue] forKey:aKey];
}

@end

@implementation NSDictionary (EXDictionary)

- (NSPoint)pointForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(pointValue)] ? [value pointValue] : NSZeroPoint;
}

- (NSSize)sizeForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(sizeValue)] ? [value sizeValue] : NSZeroSize;
}

- (NSRect)rectForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(rectValue)] ? [value rectValue] : NSZeroRect;
}

- (NSRange)rangeForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(rangeValue)] ? [value rangeValue] : NSMakeRange(NSNotFound, 0);
}

- (long long)longLongForKey:(id)aKey
{
    return [[self objectForKey:aKey] longLongValue];
}

- (int)intForKey:(id)aKey
{
    return [[self objectForKey:aKey] intValue];
}

- (BOOL)boolForKey:(id)aKey
{
    return [[self objectForKey:aKey] boolValue];
}

- (double)doubleForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0.0;
}

- (float)floatForKey:(id)aKey
{
    id value = [self objectForKey:aKey];
    return [value respondsToSelector:@selector(floatValue)] ? [value floatValue] : 0.0f;
}

@end

@implementation NSDictionary (EXDictionaryCreation)

+ (NSDictionary *)dictionaryNamed:(NSString *)aName
{
    return [self dictionaryNamed:aName inBundle:[NSBundle mainBundle]];
}

// Tries the name as given when it has an extension, then with ".list", then
// ".plist", then with no extension.
+ (NSDictionary *)dictionaryNamed:(NSString *)aName inBundle:(NSBundle *)aBundle
{
    NSString *extension = [aName pathExtension];
    NSString *path;
    NSDictionary *dictionary;
    if ([extension length]) {
        path = [aBundle pathForResource:[aName stringByDeletingPathExtension] ofType:extension];
        if (path && (dictionary = [NSDictionary dictionaryWithContentsOfFile:path]))
            return dictionary;
    }
    path = [aBundle pathForResource:aName ofType:@"list"];
    if (path && (dictionary = [NSDictionary dictionaryWithContentsOfFile:path]))
        return dictionary;
    path = [aBundle pathForResource:aName ofType:@"plist"];
    if (path && (dictionary = [NSDictionary dictionaryWithContentsOfFile:path]))
        return dictionary;
    path = [aBundle pathForResource:aName ofType:nil];
    return path ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
}

@end

@implementation NSDictionary (EXDictionaryValues)

- (NSPoint)pointValue
{
    return NSMakePoint([self floatForKey:@"x"], [self floatForKey:@"y"]);
}

- (NSSize)sizeValue
{
    return NSMakeSize([self floatForKey:@"width"], [self floatForKey:@"height"]);
}

- (NSRect)rectValue
{
    NSRect rect;
    id origin = [self objectForKey:@"origin"];
    id size = [self objectForKey:@"size"];
    if ([origin respondsToSelector:@selector(pointValue)] && [size respondsToSelector:@selector(sizeValue)]) {
        rect.origin = [origin pointValue];
        rect.size = [size sizeValue];
    } else {
        rect.origin = [self pointValue];
        rect.size = [self sizeValue];
    }
    return rect;
}

- (NSRange)rangeValue
{
    id location = [self objectForKey:@"location"];
    id length = [self objectForKey:@"length"];
    if (!location || !length)
        return NSMakeRange(NSNotFound, 0);
    return NSMakeRange([location intValue], [length intValue]);
}

@end

@implementation NSArray (EXArrayValues)

- (NSPoint)pointValue
{
    if ([self count] < 2)
        return NSZeroPoint;
    return NSMakePoint([[self objectAtIndex:0] floatValue], [[self objectAtIndex:1] floatValue]);
}

- (NSSize)sizeValue
{
    if ([self count] < 2)
        return NSZeroSize;
    return NSMakeSize([[self objectAtIndex:0] floatValue], [[self objectAtIndex:1] floatValue]);
}

// Four numbers are x, y, width, height; two entries are an origin and a size.
- (NSRect)rectValue
{
    NSRect rect = NSZeroRect;
    if ([self count] >= 4) {
        rect = NSMakeRect([[self objectAtIndex:0] floatValue], [[self objectAtIndex:1] floatValue], [[self objectAtIndex:2] floatValue], [[self objectAtIndex:3] floatValue]);
    } else if ([self count] > 1) {
        id origin = [self objectAtIndex:0];
        id size = [self objectAtIndex:1];
        if ([origin respondsToSelector:@selector(pointValue)])
            rect.origin = [origin pointValue];
        if ([size respondsToSelector:@selector(sizeValue)])
            rect.size = [size sizeValue];
    }
    return rect;
}

- (NSRange)rangeValue
{
    if ([self count] < 2)
        return NSMakeRange(NSNotFound, 0);
    return NSMakeRange([[self objectAtIndex:0] intValue], [[self objectAtIndex:1] intValue]);
}

@end

NSString *EXDocumentsDirectory(void)
{
    NSString *name = [[NSBundle mainBundle] localizedStringForKey:@"Documents" value:@"" table:nil];
    NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:name];
    NSFileManager *manager = [NSFileManager defaultManager];
    if (![manager fileExistsAtPath:path]) {
        path = NSHomeDirectory();
        if (![manager fileExistsAtPath:path])
            path = [@"/" stringByAppendingPathComponent:name];
        if (![manager fileExistsAtPath:path])
            path = @"/";
    }
    return path;
}

void EXGlobalQTLock(void)
{
    [[EXQuickTime globalQTLock] lock];
}

BOOL EXGlobalQTTryLock(void)
{
    return [[EXQuickTime globalQTLock] tryLock];
}

void EXGlobalQTUnlock(void)
{
    [[EXQuickTime globalQTLock] unlock];
}

// The original walked QuickTime's Component Manager; there is no equivalent.
void EXPrintAllComponentsForDescription(int aDescription)
{
}
