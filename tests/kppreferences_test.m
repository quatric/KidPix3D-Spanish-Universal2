// The preferences model: the original's tags and names, the shell's defaults, storing and resetting.
#import <Foundation/Foundation.h>
#import "../src/App/KPPreferences.h"

static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

int main(void)
{
    @autoreleasepool {
        [KPPreferences resetAll];
        CHECK([[KPPreferences pageNames] count] == 4);
        NSUInteger tagCount = 0;
        for (NSInteger page = 0; page < 4; page++)
            for (NSNumber *tag in [KPPreferences tagsOfPage:page]) {
                tagCount++;
                CHECK([KPPreferences nameForTag:[tag intValue]] != nil);                 // every tag of a page is named
                CHECK([KPPreferences defaultForTag:[tag intValue]] != nil);
                CHECK(([[tag stringValue] hasPrefix:[NSString stringWithFormat:@"%ld", (long)page + 1]]));   // 1xx General ... 4xx Help
            }
        CHECK(tagCount == 24);
        CHECK([[KPPreferences nameForTag:KPPrefToolSounds] isEqualToString:@"Tool Sounds"]);
        CHECK([[KPPreferences nameForTag:KPPrefSlideInterval] isEqualToString:@"Slide Show Interval"]);
        CHECK([[KPPreferences nameForTag:KPPrefLastPage] isEqualToString:@"Last Preferences Active Page"]);
        CHECK([KPPreferences nameForTag:999] == nil && [KPPreferences nameForTag:501] == nil);   // no Updates page

        CHECK([KPPreferences boolForTag:KPPrefToolSounds] == YES);                       // defaults
        CHECK([KPPreferences doubleForTag:KPPrefSlideInterval] == 3.0);
        CHECK([KPPreferences integerForTag:KPPrefTransition] == 0 && [KPPreferences integerForTag:KPPrefTransitionSound] == -1);
        CHECK([[KPPreferences stringForTag:KPPrefAuthorName] isEqualToString:@""]);
        CHECK([[KPPreferences valueForTag:KPPrefBackgroundColor] count] == 3);

        [KPPreferences setValue:@NO forTag:KPPrefToolSounds];                            // stored values win
        [KPPreferences setValue:@7.5 forTag:KPPrefSlideInterval];
        [KPPreferences setValue:@"Ada" forTag:KPPrefAuthorName];
        CHECK([KPPreferences boolForTag:KPPrefToolSounds] == NO);
        CHECK([KPPreferences doubleForTag:KPPrefSlideInterval] == 7.5);
        CHECK([[KPPreferences stringForTag:KPPrefAuthorName] isEqualToString:@"Ada"]);
        [KPPreferences setValue:@"x" forTag:999];                                        // unknown tags are ignored
        CHECK([[NSUserDefaults standardUserDefaults] objectForKey:@"KPPref999"] == nil);
        CHECK([[KPPreferences stringForTag:KPPrefSlideInterval] isEqualToString:@""]);    // a number is not a string

        [KPPreferences resetAll];
        CHECK([KPPreferences boolForTag:KPPrefToolSounds] == YES && [KPPreferences doubleForTag:KPPrefSlideInterval] == 3.0);
        printf("kppreferences_test: %d failures\n", fails);
    }
    return fails;
}
