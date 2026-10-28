#import <Foundation/Foundation.h>
#import "SMKCheckForUpdates.h"

CFStringRef kCFUCheckForUpdatesStartedNotificationName = CFSTR("CFUCheckForUpdatesStartedNotification");
CFStringRef kCFUCheckForUpdatesCompletedNotificationName = CFSTR("CFUCheckForUpdatesCompletedNotification");
CFStringRef kCFUCheckForUpdatesFailedNotificationName = CFSTR("CFUCheckForUpdatesFailedNotification");
CFStringRef kCFUCheckForUpdatesTerminatedNotificationName = CFSTR("CFUCheckForUpdatesTerminatedNotification");

static NSURLSessionDataTask *EXUpdateTask = nil;
static NSString *EXUpdateObject = nil;

static void EXPostUpdateNotification(CFStringRef aName, NSString *anObject, NSDictionary *anInfo)
{
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(), aName, (CFStringRef)anObject, (CFDictionaryRef)anInfo, true);
}

void CFUCheckForUpdates(CFStringRef aURL, CFStringRef anObject)
{
    if (!aURL || !anObject)
        return;
    @synchronized([NSURLSession class]) {
        [EXUpdateTask cancel];
        [EXUpdateTask release];
        EXUpdateTask = nil;
        [EXUpdateObject release];
        EXUpdateObject = [(NSString *)anObject copy];
    }
    NSURL *url = [NSURL URLWithString:(NSString *)aURL];
    NSString *object = [[(NSString *)anObject copy] autorelease];
    if (!url) {
        EXPostUpdateNotification(kCFUCheckForUpdatesFailedNotificationName, object, nil);
        return;
    }
    NSURLRequest *request = [NSURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:60];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSDictionary *info = nil;
        if (data && !error)
            info = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:NULL];
        if ([info isKindOfClass:[NSDictionary class]])
            EXPostUpdateNotification(kCFUCheckForUpdatesCompletedNotificationName, object, info);
        else if (!error || error.code != NSURLErrorCancelled)
            EXPostUpdateNotification(kCFUCheckForUpdatesFailedNotificationName, object, nil);
    }];
    @synchronized([NSURLSession class]) {
        EXUpdateTask = [task retain];
    }
    EXPostUpdateNotification(kCFUCheckForUpdatesStartedNotificationName, object, nil);
    [task resume];
}

void CFUTerminateCheckForUpdates(void)
{
    NSString *object = nil;
    @synchronized([NSURLSession class]) {
        [EXUpdateTask cancel];
        [EXUpdateTask release];
        EXUpdateTask = nil;
        object = [[EXUpdateObject retain] autorelease];
    }
    if (object)
        EXPostUpdateNotification(kCFUCheckForUpdatesTerminatedNotificationName, object, nil);
}
