#import "../src/Pad/KPXMLBufferWriter.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
int main(void)
{
    @autoreleasepool {
        KPXMLBufferWriter *w = [[[KPXMLBufferWriter alloc] init] autorelease];
        CHECK([w endWriting] == nil);
        [w startWriting];
        [w startElementWithName:@"page"];
        [w addAttributeWithName:@"id" content:@"a&b"];
        [w addVersionWithName:@"version" compatibility:2 modification:7];
        [w addElementWithName:@"width" intValue:-640];
        [w addElementWithName:@"count" unsignedIntValue:4000000000u];
        [w addElementWithName:@"flag" boolValue:YES];
        [w addElementWithName:@"scale" doubleValue:1.5];
        [w addElementWithName:@"name" stringValue:@"Kid <Pix>"];
        [w addElementWithName:@"skipped" stringValue:nil];
        [w startElementWithName:@"empty"];
        [w closeElement];
        [w closeElement];
        NSString *xml = [[[NSString alloc] initWithData:[w endWriting] encoding:NSUTF8StringEncoding] autorelease];
        CHECK([xml hasPrefix:@"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"]);
        CHECK([xml containsString:@"<page id=\"a&amp;b\">"]);
        CHECK([xml containsString:@"<version>131079</version>"]);          // 2 << 16 | 7
        CHECK([xml containsString:@"<width>-640</width>"] && [xml containsString:@"<count>4000000000</count>"]);
        CHECK([xml containsString:@"<flag>1</flag>"] && [xml containsString:@"<scale>1.500000</scale>"]);
        CHECK([xml containsString:@"<name>Kid &lt;Pix&gt;</name>"] && ![xml containsString:@"skipped"]);
        CHECK([xml containsString:@"<empty></empty>"]);                    // a full end tag
        CHECK([xml containsString:@"\n <width>"]);                         // indented by one space (libxml2's default indent string)
        CHECK([xml hasSuffix:@"</page>\n"]);
        // a second document reuses the writer
        [w startWriting];
        [w addElementWithName:@"x" intValue:1];
        NSString *second = [[[NSString alloc] initWithData:[w endWriting] encoding:NSUTF8StringEncoding] autorelease];
        CHECK([second containsString:@"<x>1</x>"] && ![second containsString:@"page"]);
    }
    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails != 0;
}
