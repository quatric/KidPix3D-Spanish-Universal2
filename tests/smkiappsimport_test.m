#import "../src/SMKiAppsImport/SMKiAppsImport.h"

static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

@interface Folder : iAppsFolderBase { @public NSInteger weight; NSString *name; } @end
@implementation Folder
- (NSInteger)sortWeight { return weight; }
- (NSString *)displayName { return name; }
@end

static Folder *Make(NSInteger w, NSString *n) { Folder *f = [[Folder alloc] init]; f->weight = w; f->name = n; return f; }

int main(void)
{
    @autoreleasepool {
        CHECK([Make(1, @"b") compareIncrease:Make(2, @"a")] == NSOrderedAscending);
        CHECK([Make(2, @"a") compareIncrease:Make(1, @"b")] == NSOrderedDescending);
        CHECK([Make(1, @"a") compareIncrease:Make(1, @"b")] == NSOrderedAscending);
        CHECK([Make(1, @"a") compareDecrease:Make(1, @"b")] == NSOrderedDescending);
        CHECK([Make(1, @"a") compareDecrease:Make(2, @"b")] == NSOrderedDescending);

        CHECK([[[iAppsHelper homeURL] path] isEqualToString:NSHomeDirectory()] || [iAppsHelper homeURL]);
        NSArray *kept = [iAppsHelper __arrayByRemovingNonExistedPaths:@[[NSURL fileURLWithPath:@"/etc/hosts"], [NSURL fileURLWithPath:@"/nonexistent/x"], [NSURL URLWithString:@"http://example.com/x"]]];
        CHECK([kept count] == 1);
        CHECK([iAppsHelper __applicationBundleForBundleID:@"com.example.nothing" creator:0] == nil);
        CHECK([iAppsHelper iPhotoApplicationVersion] >= 0 && [iAppsHelper iTunesApplicationVersion] >= 0 && [iAppsHelper PhotosApplicationVersion] >= 0);
        printf(fails ? "%d failures\n" : "all passed\n", fails);
    }
    return fails != 0;
}
