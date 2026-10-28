#import <Foundation/Foundation.h>

@interface NSString (SMKAudioFoundationEXUniqueFilename)
// path with extension appended, or, when that file exists, with "_N" added to
// the name (an existing "_N" suffix is incremented) until it does not.
+ (NSString *)_audioCreateUniqueFilename:(NSString *)path extension:(NSString *)extension;
@end

@interface NSString (SMKAudioFoundationEXMacTypes)
- (id)initWithPascalString:(const char *)pstr;
// The OSType a 4 character string, or one wrapped in quotes (6 characters), spells; 0 otherwise.
- (uint32_t)fourCharCode;
@end
