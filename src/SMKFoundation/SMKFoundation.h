#import <Foundation/Foundation.h>

@interface EXBundleID : NSObject
+ (NSBundle *)bundle;
+ (NSDictionary *)infoDictionary;
+ (FourCharCode)signature;
+ (NSString *)identifier;
+ (NSDictionary *)dictionaryNamed:(NSString *)aName;
+ (NSString *)localizedString:(NSString *)aString;
+ (NSString *)localizedString:(NSString *)aString fromTable:(NSString *)aTable;
@end

@interface EXQuickTime : NSObject
+ (NSRecursiveLock *)globalQTLock;
@end

@interface NSException (EXOSStatusError)
+ (void)raiseError:(long)aError name:(NSString *)aName format:(NSString *)aFormat;
+ (void)raiseError:(long)aError name:(NSString *)aName format:(NSString *)aFormat arguments:(va_list)aArgs;
- (long)statusError;
@end

@interface NSString (EXMacTypes)
+ (NSString *)stringWithFourCharCode:(FourCharCode)aCode;
+ (NSString *)stringWithPascalString:(const unsigned char *)aString;
- (id)initWithPascalString:(const unsigned char *)aString;
- (FourCharCode)fourCharCode;
@end

@interface NSMutableString (EXReplacement)
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace;
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch;
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace replaceOptions:(int)aReplaceOptions;
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions;
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions range:(NSRange)aRange;
- (BOOL)replaceString:(NSString *)aFind withString:(NSString *)aReplace searchOptions:(NSUInteger)aSearch replaceOptions:(int)aReplaceOptions range:(NSRange)aRange delimiterCharacters:(NSCharacterSet *)aDelimiters wordCharacters:(NSCharacterSet *)aWordCharacters;
@end

@interface NSString (EXSeparation)
- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet;
- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions;
- (NSArray *)componentsSeparatedByCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions range:(NSRange)aRange;
@end

@interface NSMutableString (EXMutableStringExtensions)
- (void)clear;
@end

@interface NSString (EXUniqueFilename)
+ (NSString *)createUniqueFilename:(NSString *)aPath extension:(NSString *)aExtension;
@end

@interface NSString (EXSearching)
- (BOOL)containsString:(NSString *)aString;
- (NSUInteger)indexOfCharacter:(unichar)aCharacter;
- (NSUInteger)locationOfString:(NSString *)aString;
- (NSUInteger)locationOfString:(NSString *)aString options:(NSUInteger)aOptions;
- (NSUInteger)countOfString:(NSString *)aString;
- (NSUInteger)countOfString:(NSString *)aString options:(NSUInteger)aOptions;
- (NSUInteger)countOfCharacterFromSet:(NSCharacterSet *)aSet;
- (NSUInteger)countOfCharacterFromSet:(NSCharacterSet *)aSet options:(NSUInteger)aOptions;
- (NSString *)stringByTrimmingWhitespaceCharacters;
- (NSString *)_pumaStringByTrimmingCharactersInSet:(NSCharacterSet *)aSet;
@end

@interface NSString (BOOLValue)
+ (NSString *)stringWithInt:(int)aValue;
- (BOOL)boolValue;
- (char)charValue;
@end

@interface NSString (EXCharacters)
+ (NSString *)newlineString;
@end

@interface NSMutableDictionary (EXMutableDictionary)
- (void)setPoint:(NSPoint)aPoint forKey:(id)aKey;
- (void)setSize:(NSSize)aSize forKey:(id)aKey;
- (void)setRect:(NSRect)aRect forKey:(id)aKey;
- (void)setRange:(NSRange)aRange forKey:(id)aKey;
- (void)setLongLong:(long long)aValue forKey:(id)aKey;
- (void)setInt:(int)aValue forKey:(id)aKey;
- (void)setBool:(BOOL)aValue forKey:(id)aKey;
- (void)setDouble:(double)aValue forKey:(id)aKey;
- (void)setFloat:(float)aValue forKey:(id)aKey;
@end

@interface NSDictionary (EXDictionary)
- (NSPoint)pointForKey:(id)aKey;
- (NSSize)sizeForKey:(id)aKey;
- (NSRect)rectForKey:(id)aKey;
- (NSRange)rangeForKey:(id)aKey;
- (long long)longLongForKey:(id)aKey;
- (int)intForKey:(id)aKey;
- (BOOL)boolForKey:(id)aKey;
- (double)doubleForKey:(id)aKey;
- (float)floatForKey:(id)aKey;
@end

@interface NSDictionary (EXDictionaryCreation)
+ (NSDictionary *)dictionaryNamed:(NSString *)aName;
+ (NSDictionary *)dictionaryNamed:(NSString *)aName inBundle:(NSBundle *)aBundle;
@end

@interface NSDictionary (EXDictionaryValues)
- (NSPoint)pointValue;
- (NSSize)sizeValue;
- (NSRect)rectValue;
- (NSRange)rangeValue;
@end

@interface NSArray (EXArrayValues)
- (NSPoint)pointValue;
- (NSSize)sizeValue;
- (NSRect)rectValue;
- (NSRange)rangeValue;
@end

FOUNDATION_EXPORT NSString *EXDocumentsDirectory(void);
FOUNDATION_EXPORT void EXGlobalQTLock(void);
FOUNDATION_EXPORT BOOL EXGlobalQTTryLock(void);
FOUNDATION_EXPORT void EXGlobalQTUnlock(void);
FOUNDATION_EXPORT void EXPrintAllComponentsForDescription(int aDescription);
