#import "KPXMLBufferWriter.h"
#include <libxml/xmlwriter.h>

@implementation KPXMLBufferWriter {
    xmlBufferPtr _buffer;
    xmlTextWriterPtr _writer;
    unsigned _writtenBytes;
}

+ (NSException *)exceptionFromLastError
{
    return [NSException exceptionWithName:@"KPXMLBufferWriterException" reason:@"libxml2 text writer error" userInfo:nil];
}

- (void)clear
{
    if (_writer) { xmlFreeTextWriter(_writer); _writer = NULL; }
    if (_buffer) { xmlBufferFree(_buffer); _buffer = NULL; }
    _writtenBytes = 0;
}

- (void)dealloc
{
    [self clear];
    [super dealloc];
}

- (void)startWriting
{
    [self clear];
    _buffer = xmlBufferCreate();
    if (_buffer) _writer = xmlNewTextWriterMemory(_buffer, 0);
    if (!_writer || xmlTextWriterSetIndent(_writer, 1) == -1)
        @throw [KPXMLBufferWriter exceptionFromLastError];
    int n = xmlTextWriterStartDocument(_writer, "1.0", "UTF-8", "yes");
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
}

- (NSData *)endWriting
{
    if (!_writer) return nil;
    int n = xmlTextWriterEndDocument(_writer);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
    n = xmlTextWriterFlush(_writer);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
    return [NSData dataWithBytes:_buffer->content length:_buffer->use];
}

- (void)startElementWithName:(NSString *)name
{
    int n = xmlTextWriterStartElement(_writer, (const xmlChar *)[name UTF8String]);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
}

- (void)closeElement
{
    int n = xmlTextWriterFullEndElement(_writer);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
}

- (void)addText:(NSString *)text
{
    int n = xmlTextWriterWriteString(_writer, (const xmlChar *)[text UTF8String]);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
}

- (void)addAttributeWithName:(NSString *)name content:(NSString *)content
{
    int n = xmlTextWriterWriteAttribute(_writer, (const xmlChar *)[name UTF8String], (const xmlChar *)[content UTF8String]);
    if (n == -1) @throw [KPXMLBufferWriter exceptionFromLastError];
    _writtenBytes += n;
}

- (void)addElementWithName:(NSString *)name stringValue:(NSString *)value
{
    if (!value) return;
    [self startElementWithName:name];
    [self addText:value];
    [self closeElement];
}

- (void)addElementWithName:(NSString *)name intValue:(int)value { [self addElementWithName:name stringValue:[NSString stringWithFormat:@"%d", value]]; }
- (void)addElementWithName:(NSString *)name unsignedIntValue:(unsigned)value { [self addElementWithName:name stringValue:[NSString stringWithFormat:@"%u", value]]; }
- (void)addElementWithName:(NSString *)name boolValue:(BOOL)value { [self addElementWithName:name stringValue:[NSString stringWithFormat:@"%d", (int)value]]; }
- (void)addElementWithName:(NSString *)name doubleValue:(double)value { [self addElementWithName:name stringValue:[NSString stringWithFormat:@"%f", value]]; }

- (void)addVersionWithName:(NSString *)name compatibility:(unsigned short)compatibility modification:(unsigned short)modification
{
    [self addElementWithName:name stringValue:[NSString stringWithFormat:@"%u", ((unsigned)compatibility << 16) | modification]];
}

@end
