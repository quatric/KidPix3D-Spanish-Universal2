#import "../src/SMKFoundation/SMKFoundation.h"
#include <dlfcn.h>
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
int main(int argc, char **argv)
{
    @autoreleasepool {
        int fails = 0;
        if (!dlopen(argv[1], RTLD_NOW)) { printf("dlopen: %s\n", dlerror()); return 2; }
        CHECK([@"hello world hello" countOfString:@"hello"] == 2);
        CHECK([@"a,b,,c" componentsSeparatedByCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@","]].count == 4);
        CHECK([@"  x \n" stringByTrimmingWhitespaceCharacters].length == 1);
        CHECK([@"yes" boolValue] && [@"TRUE" boolValue] && [@"2" boolValue] && ![@"no" boolValue]);
        CHECK([[NSString stringWithFourCharCode:'APPL'] isEqualToString:@"APPL"]);
        CHECK([@"APPL" fourCharCode] == 'APPL');
        NSMutableString *s = [NSMutableString stringWithString:@"cat concat cat"];
        CHECK([s replaceString:@"cat" withString:@"dog" replaceOptions:1 | 8]);
        CHECK([s isEqualToString:@"dog concat dog"]);
        NSMutableDictionary *d = [NSMutableDictionary dictionary];
        [d setRect:NSMakeRect(1, 2, 3, 4) forKey:@"r"];
        [d setInt:7 forKey:@"i"];
        CHECK(NSEqualRects([d rectForKey:@"r"], NSMakeRect(1, 2, 3, 4)));
        CHECK([d intForKey:@"i"] == 7);
        CHECK([d rangeForKey:@"none"].location == NSNotFound);
        NSArray *a = @[@1, @2, @3, @4];
        CHECK(NSEqualRects([a rectValue], NSMakeRect(1, 2, 3, 4)));
        CHECK([[NSString createUniqueFilename:@"/nonexistent/x" extension:@"tif"] isEqualToString:@"/nonexistent/x.tif"]);
        EXGlobalQTLock(); CHECK(EXGlobalQTTryLock()); EXGlobalQTUnlock(); EXGlobalQTUnlock();
        printf(fails ? "%d failures\n" : "all passed\n", fails);
        return fails;
    }
}
