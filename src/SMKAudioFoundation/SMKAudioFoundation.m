#import "SMKAudioFoundation.h"

@implementation NSString (SMKAudioFoundationEXUniqueFilename)

+ (NSString *)_audioCreateUniqueFilename:(NSString *)path extension:(NSString *)extension
{
    NSString *candidate = [extension length] ? [path stringByAppendingPathExtension:extension] : path;
    if (![[NSFileManager defaultManager] fileExistsAtPath:candidate])
        return candidate;
    NSString *name = [path lastPathComponent];
    NSArray *parts = [name componentsSeparatedByString:@"_"];
    NSString *last = [parts lastObject];
    int number = 0;
    if ([parts count] > 1) {
        number = [last intValue];
        if (number != 0)
            name = [name substringToIndex:[name length] - 1 - [last length]];
    }
    name = [name stringByAppendingFormat:@"_%i", number + 1];
    return [self _audioCreateUniqueFilename:[[path stringByDeletingLastPathComponent] stringByAppendingPathComponent:name] extension:extension];
}

@end

@implementation NSString (SMKAudioFoundationEXMacTypes)

- (id)initWithPascalString:(const char *)pstr
{
    if (!pstr)
        return [self init];
    // The original copies from pstr + 2, one byte past the text.
    size_t length = (unsigned char)pstr[0];
    char *copy = malloc(length + 1);
    memcpy(copy, pstr + 1, length);
    copy[length] = 0;
    self = [self initWithUTF8String:copy];
    free(copy);
    return self;
}

- (uint32_t)fourCharCode
{
    const unsigned char *bytes = (const unsigned char *)[self UTF8String];
    if ([self length] == 6)
        bytes++;
    else if ([self length] != 4)
        return 0;
    return (uint32_t)bytes[0] << 24 | (uint32_t)bytes[1] << 16 | (uint32_t)bytes[2] << 8 | bytes[3];
}

@end
