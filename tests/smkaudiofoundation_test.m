#import "../src/SMKAudioFoundation/SMKAudioFoundation.h"

static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

int main(void)
{
    @autoreleasepool {
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"smkaudio_test"];
        [[NSFileManager defaultManager] removeItemAtPath:dir error:NULL];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
        NSString *base = [dir stringByAppendingPathComponent:@"take"];
        CHECK([[NSString _audioCreateUniqueFilename:base extension:@"aif"] isEqualToString:[base stringByAppendingPathExtension:@"aif"]]);
        [@"x" writeToFile:[base stringByAppendingPathExtension:@"aif"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        NSString *one = [NSString _audioCreateUniqueFilename:base extension:@"aif"];
        CHECK([[one lastPathComponent] isEqualToString:@"take_1.aif"]);
        [@"x" writeToFile:one atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        CHECK([[[NSString _audioCreateUniqueFilename:base extension:@"aif"] lastPathComponent] isEqualToString:@"take_2.aif"]);
        CHECK([[NSString _audioCreateUniqueFilename:base extension:@""] isEqualToString:base]);
        [[NSFileManager defaultManager] removeItemAtPath:dir error:NULL];

        CHECK([@"AIFF" fourCharCode] == 0x41494646);
        CHECK([@"'AIFF'" fourCharCode] == 0x41494646);
        CHECK([@"abc" fourCharCode] == 0);
        const char pstr[] = {5, 'h', 'e', 'l', 'l', 'o'};
        CHECK([[[NSString alloc] initWithPascalString:pstr] isEqualToString:@"hello"]);
        CHECK([[[NSString alloc] initWithPascalString:NULL] length] == 0);
        printf(fails ? "%d failures\n" : "all passed\n", fails);
    }
    return fails != 0;
}
