#import <Foundation/Foundation.h>

// An item of the iApps import panel's folder list.
@protocol iAppsFolder <NSObject>
- (NSInteger)sortWeight;
- (NSString *)displayName;
@end

@interface iAppsFolderBase : NSObject <iAppsFolder>
// Ascending by sortWeight, then by displayName.
- (NSComparisonResult)compareIncrease:(id<iAppsFolder>)other;
- (NSComparisonResult)compareDecrease:(id<iAppsFolder>)other;
@end

@interface iAppsHelper : NSObject
+ (NSURL *)homeURL;
// The readable file URLs among urls, as plain file URLs (aliases resolved).
+ (NSArray *)__arrayByRemovingNonExistedPaths:(NSArray *)urls;
+ (NSBundle *)__applicationBundleForBundleID:(NSString *)bundleID creator:(uint32_t)creator;
+ (float)PhotosApplicationVersion;
+ (float)iPhotoApplicationVersion;
+ (float)iTunesApplicationVersion;
+ (BOOL)PhotosApplicationVersionSupported;  // 1.0 or later
+ (BOOL)iPhotoApplicationVersionSupported;
+ (BOOL)iTunesApplicationVersionSupported;
@end
