// XML writer of the Pad document serialization (KPXMLBufferWriter, 0x001df0ab-0x001df7fc): an indenting
// libxml2 text writer into a memory buffer, started with an XML 1.0 UTF-8 standalone declaration.
// Failures throw an NSException, like the original (exceptionFromLastError).
#import <Foundation/Foundation.h>

@interface KPXMLBufferWriter : NSObject
- (void)startWriting;
- (NSData *)endWriting;                       // nil when nothing was started
- (void)clear;
- (void)startElementWithName:(NSString *)name;
- (void)closeElement;                         // always a full end tag, never <a/>
- (void)addText:(NSString *)text;
- (void)addAttributeWithName:(NSString *)name content:(NSString *)content;
- (void)addElementWithName:(NSString *)name stringValue:(NSString *)value;   // nothing is written for nil
- (void)addElementWithName:(NSString *)name intValue:(int)value;
- (void)addElementWithName:(NSString *)name unsignedIntValue:(unsigned)value;
- (void)addElementWithName:(NSString *)name boolValue:(BOOL)value;           // 0 or 1
- (void)addElementWithName:(NSString *)name doubleValue:(double)value;       // "%f"
- (void)addVersionWithName:(NSString *)name compatibility:(unsigned short)compatibility modification:(unsigned short)modification;
@end
