#import "SMKiMovieExport.h"

static iMovieKeywordTranslator *sharedTranslator;

@implementation iMovieKeywordTranslator

+ (iMovieKeywordTranslator *)sharedTranslator
{
    if (!sharedTranslator)
        sharedTranslator = [[self alloc] initWithBundle:[NSBundle bundleForClass:self] keywordTable:@"iMovieProject"];
    return sharedTranslator;
}

- (id)initWithBundle:(NSBundle *)bundle keywordTable:(NSString *)table
{
    if ((self = [super init])) {
        _bundle = [bundle retain];
        _keywordTable = [table retain];
    }
    return self;
}

- (NSString *)keywordForKey:(NSString *)key
{
    return [_bundle localizedStringForKey:key value:@"" table:_keywordTable];
}

- (void)dealloc
{
    [_bundle release];
    [_keywordTable release];
    [super dealloc];
}

@end

@implementation iMovieFileAccessor

- (id)init
{
    if ((self = [super init]))
        _translator = [[iMovieKeywordTranslator sharedTranslator] retain];
    return self;
}

- (NSString *)keywordForKey:(NSString *)key
{
    return [_translator keywordForKey:key];
}

// Error -8885 is the original's OSStatus for an unknown standard.
- (void)raiseUnknown:(SEL)selector
{
    [NSException raise:@"OSStatusError" format:@"error %d in %s %p %s", -8885, object_getClassName(self), self, sel_getName(selector)];
}

- (NSString *)videoStandardForID:(int)standardID
{
    switch (standardID) {
    case iMovieVideoStandardNone:
        return nil;
    case iMovieVideoStandardNTSC:
        return [self keywordForKey:@"VideoStandardNTSC"];
    case iMovieVideoStandardPAL:
        return [self keywordForKey:@"VideoStandardPAL"];
    case iMovieVideoStandardiPod:
        return [self keywordForKey:@"VideoStandardiPod"];
    }
    [self raiseUnknown:_cmd];
    return nil;
}

- (NSString *)iMovieHDVideoStandardForID:(int)standardID
{
    switch (standardID) {
    case iMovieVideoStandardNone:
        return nil;
    case iMovieVideoStandardNTSC:
        return [self keywordForKey:@"iMovieHD_VideoStandardNTSC"];
    case iMovieVideoStandardPAL:
        return [self keywordForKey:@"iMovieHD_VideoStandardPAL"];
    case iMovieVideoStandardiPod:
        return [self keywordForKey:@"iMovieHD_VideoStandardiPod"];
    }
    [self raiseUnknown:_cmd];
    return nil;
}

- (int)idForVideoStandard:(NSString *)keyword
{
    if (!keyword)
        return iMovieVideoStandardNone;
    if ([keyword isEqual:[self keywordForKey:@"VideoStandardNTSC"]])
        return iMovieVideoStandardNTSC;
    if ([keyword isEqual:[self keywordForKey:@"VideoStandardPAL"]])
        return iMovieVideoStandardPAL;
    if ([keyword isEqual:[self keywordForKey:@"VideoStandardiPod"]])
        return iMovieVideoStandardiPod;
    [self raiseUnknown:_cmd];
    return 0;
}

- (void)dealloc
{
    [_translator release];
    [super dealloc];
}

@end

@implementation iMovieProcessStringManager

+ (NSString *)humanReadableDescriptionForProcess:(int)process withName:(NSString *)name notification:(int)notification
{
    NSString *format;
    if (notification == 3)
        return NSLocalizedString(@"", @"");
    switch (process) {
    case 0:
        return NSLocalizedString(@"", @"");
    case 1:
        format = @"Creation of track %@";
        break;
    case 2:
        format = @"Creation of project file %@";
        break;
    case 3:
        format = @"Moving %@ to descination";
        break;
    default:
        return nil;
    }
    return [NSString stringWithFormat:[[NSBundle bundleForClass:self] localizedStringForKey:format value:format table:nil], name];
}

@end
