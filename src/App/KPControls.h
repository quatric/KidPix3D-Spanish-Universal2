// Small controls and helpers from the original: RLimitedStringFormatter, RNumberTextFormatter, RLinkButton,
// RProgressIndicator and KPXMLBufferWriter.
#import <Cocoa/Cocoa.h>

// Text-field formatter that refuses input longer than maxLength (after trimming), optionally beeping.
@interface KPLimitedStringFormatter : NSFormatter
@property(assign) NSUInteger maxLength;
@property(copy) NSCharacterSet *trimmingCharacterSet;
@property(assign, getter=isSoundAlertAllowed) BOOL soundAlertAllowed;
- (NSString *)formattedStringForString:(NSString *)s;   // trimmed, then cut to maxLength
@end

// Number field: digits and one decimal separator, at most maxLength characters and `precision` decimals.
@interface KPNumberTextFormatter : NSNumberFormatter
@property(assign) NSUInteger maxLength;
@property(assign) NSUInteger precision;
+ (instancetype)formatterWithMaxLength:(NSUInteger)maxLength precision:(NSUInteger)precision;
- (BOOL)isTypingValid:(NSString *)partial errorDescription:(NSString **)error;
@end

// A button that shows the pointing-hand cursor over itself.
@interface KPLinkButton : NSButton
@end

// The spinning "chasing" strip: a sprite sheet of square frames stepped by a 0.04 s timer while running.
@interface KPProgressIndicator : NSView
@property(retain) NSImage *image;               // frames stacked vertically, each as tall as the image is wide
- (void)start;
- (void)stop;
- (BOOL)isRunning;
- (NSUInteger)frameCount;
- (NSUInteger)currentFrame;
- (void)advance;                                // one timer step (public for tests)
@end

// Indented XML text writer (the original wrote through libxml2's xmlTextWriter).
@interface KPXMLBufferWriter : NSObject
- (void)startWriting;
- (NSData *)endWriting;
- (void)startElementWithName:(NSString *)name;
- (void)closeElement;
- (void)addAttributeWithName:(NSString *)name content:(NSString *)content;   // only right after startElement
- (void)addText:(NSString *)text;
- (void)addElementWithName:(NSString *)name stringValue:(NSString *)value;   // nil value writes nothing
- (void)addElementWithName:(NSString *)name intValue:(int)v;
- (void)addElementWithName:(NSString *)name unsignedIntValue:(unsigned)v;
- (void)addElementWithName:(NSString *)name boolValue:(BOOL)v;
- (void)addElementWithName:(NSString *)name doubleValue:(double)v;
- (void)addVersionWithName:(NSString *)name compatibility:(unsigned short)compat modification:(unsigned short)mod;   // value = compat<<16 | mod
@end
