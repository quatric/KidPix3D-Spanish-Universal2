#import <Cocoa/Cocoa.h>
#import "../src/App/KPFontImageConsumer.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

@interface D : NSObject <KPFontImageConsumerDelegate> { @public int ok; NSMutableArray *bad; }
@end
@implementation D
- (void)providingDidSucceeded:(id)c { ok++; }
- (void)corruptedFontWithName:(NSString *)n { if (!bad) bad = [[NSMutableArray alloc] init]; [bad addObject:n]; }
@end

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        D *d = [[D alloc] init];
        NSMutableDictionary *cache = [NSMutableDictionary dictionary];
        KPFontImageConsumer *c = [[KPFontImageConsumer alloc] initWithDelegate:d fontsCache:cache fontsDescriptions:@[@"Helvetica", @"Courier"]];
        CHECK(![c isInProgress] && ![c isFillSucceeded], "idle at first");
        [c run];
        CHECK([c waitForSuccess] && [c isFillSucceeded] && ![c isInProgress], "all fonts rendered");
        CHECK(cache[@"Helvetica"] && cache[@"Courier"] && d->ok == 1, "cache filled, delegate told");
        KPFontImageConsumer *e = [[KPFontImageConsumer alloc] initWithDelegate:d fontsCache:cache fontsDescriptions:@[@"Helvetica"]];
        [e addFontDescription:@"No Such Font 123"];
        [e run];
        CHECK(![e waitForSuccess] && [d->bad containsObject:@"No Such Font 123"], "missing font reported corrupted");
    }
    puts(fails ? "kpfontimageconsumer FAILED" : "kpfontimageconsumer: all passed");
    return fails != 0;
}
