#import <Cocoa/Cocoa.h>
#import "../src/App/KPControls.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        KPLimitedStringFormatter *f = [[KPLimitedStringFormatter alloc] init];
        f.maxLength = 5;
        f.trimmingCharacterSet = [NSCharacterSet whitespaceCharacterSet];
        NSString *p = @"abcdef";
        CHECK(![f isPartialStringValid:&p proposedSelectedRange:NULL originalString:@"" originalSelectedRange:NSMakeRange(0, 0) errorDescription:NULL], "6 chars refused");
        p = @"ab cd ";
        CHECK([f isPartialStringValid:&p proposedSelectedRange:NULL originalString:@"" originalSelectedRange:NSMakeRange(0, 0) errorDescription:NULL], "trimmed length counts");
        CHECK([[f formattedStringForString:@"  abcdefgh "] isEqualToString:@"abcde"], "formatted string cut");
        CHECK([[f stringForObjectValue:@42] isEqualToString:@""], "non-string is empty");

        KPNumberTextFormatter *n = [KPNumberTextFormatter formatterWithMaxLength:6 precision:2];
        NSString *err = nil;
        CHECK([n isTypingValid:@"12" errorDescription:&err], "digits");
        CHECK([n isTypingValid:@"1.25" errorDescription:&err], "two decimals");
        CHECK(![n isTypingValid:@"1.255" errorDescription:&err], "three decimals refused");
        CHECK(![n isTypingValid:@"1.2.3" errorDescription:&err] && [err isEqualToString:@"Double dots"], "double dots");
        CHECK(![n isTypingValid:@"12345678" errorDescription:&err], "too long");
        CHECK(![n isTypingValid:@"12a" errorDescription:&err], "letters");

        KPProgressIndicator *pi = [[KPProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 16, 16)];
        pi.image = [[NSImage alloc] initWithSize:NSMakeSize(16, 64)];
        CHECK([pi frameCount] == 4 && ![pi isRunning], "frames from the sheet");
        [pi start];
        CHECK([pi isRunning], "running");
        for (int i = 0; i < 5; i++) [pi advance];
        CHECK([pi currentFrame] == 1, "wraps around");
        [pi stop];
        CHECK(![pi isRunning], "stopped");

        KPXMLBufferWriter *w = [[KPXMLBufferWriter alloc] init];
        [w startWriting];
        [w startElementWithName:@"slideshow"];
        [w addAttributeWithName:@"name" content:@"a\"b"];
        [w addVersionWithName:@"version" compatibility:1 modification:2];
        [w addElementWithName:@"loop" boolValue:YES];
        [w addElementWithName:@"title" stringValue:@"x < y"];
        [w addElementWithName:@"skipped" stringValue:nil];
        [w closeElement];
        NSString *xml = [[NSString alloc] initWithData:[w endWriting] encoding:NSUTF8StringEncoding];
        NSString *want = @"<?xml version=\"1.0\"?>\n<slideshow name=\"a&quot;b\">\n <version>65538</version>\n <loop>1</loop>\n <title>x &lt; y</title>\n</slideshow>\n";
        CHECK([xml isEqualToString:want], "xml output");
        if (![xml isEqualToString:want]) printf("%s\n", xml.UTF8String);
    }
    puts(fails ? "kpcontrols FAILED" : "kpcontrols: all passed");
    return fails != 0;
}
