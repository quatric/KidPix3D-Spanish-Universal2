#import "SMKiAppsImport.h"
#import <AppKit/AppKit.h>
#import <pwd.h>
#import <unistd.h>

@implementation iAppsFolderBase

- (NSInteger)sortWeight { return 0; }
- (NSString *)displayName { return @""; }

- (NSComparisonResult)compareIncrease:(id<iAppsFolder>)other
{
    NSAssert([self conformsToProtocol:@protocol(iAppsFolder)], @"Invalid parameter not satisfying: [self conformsToProtocol:@protocol(iAppsFolder)]");
    if ([self sortWeight] == [other sortWeight])
        return [[self displayName] compare:[other displayName]];
    return [self sortWeight] <= [other sortWeight] ? NSOrderedAscending : NSOrderedDescending;
}

- (NSComparisonResult)compareDecrease:(id<iAppsFolder>)other
{
    return [(iAppsFolderBase *)other compareIncrease:self];
}

@end

@implementation iAppsHelper

+ (NSURL *)homeURL
{
    struct passwd *entry = getpwuid(getuid());
    if (!entry || !entry->pw_dir)
        return nil;
    return [NSURL fileURLWithPath:[NSString stringWithUTF8String:entry->pw_dir] isDirectory:YES];
}

+ (NSArray *)__arrayByRemovingNonExistedPaths:(NSArray *)urls
{
    NSMutableArray *result = [NSMutableArray array];
    for (NSURL *url in urls) {
        // Resolve aliases first; an unresolvable alias ends the scan, as in the original.
        NSURL *resolved = url;
        if ([url isFileURL]) {
            NSData *bookmark = [NSURL bookmarkDataWithContentsOfURL:url error:NULL];
            if (bookmark) {
                BOOL stale = NO;
                resolved = [NSURL URLByResolvingBookmarkData:bookmark options:NSURLBookmarkResolutionWithoutUI relativeToURL:nil bookmarkDataIsStale:&stale error:NULL];
                if (!resolved)
                    break;
            }
        }
        if ([resolved isFileURL] && [[NSFileManager defaultManager] isReadableFileAtPath:[resolved path]])
            [result addObject:[NSURL fileURLWithPath:[resolved path]]];
    }
    return result;
}

// The creator code is not used: lookup is by bundle identifier only.
+ (NSBundle *)__applicationBundleForBundleID:(NSString *)bundleID creator:(uint32_t)creator
{
    NSURL *url = [[NSWorkspace sharedWorkspace] URLForApplicationWithBundleIdentifier:bundleID];
    if (![url isFileURL])
        return nil;
    return [NSBundle bundleWithPath:[[url absoluteURL] path]];
}

+ (float)versionOfApplication:(NSString *)bundleID creator:(uint32_t)creator
{
    NSBundle *bundle = [self __applicationBundleForBundleID:bundleID creator:creator];
    if (!bundle)
        return 0.0f;
    return [[[bundle infoDictionary] objectForKey:@"CFBundleShortVersionString"] floatValue];
}

+ (float)PhotosApplicationVersion { return [self versionOfApplication:@"com.apple.Photos" creator:'Phts']; }
+ (float)iPhotoApplicationVersion { return [self versionOfApplication:@"com.apple.iPhoto" creator:'iPho']; }
+ (float)iTunesApplicationVersion { return [self versionOfApplication:@"com.apple.iTunes" creator:'hook']; }

+ (BOOL)PhotosApplicationVersionSupported { return [self PhotosApplicationVersion] >= 1.0f; }
+ (BOOL)iPhotoApplicationVersionSupported { return [self iPhotoApplicationVersion] >= 1.1f; }
+ (BOOL)iTunesApplicationVersionSupported { return [self iTunesApplicationVersion] >= 3.0f; }

@end
