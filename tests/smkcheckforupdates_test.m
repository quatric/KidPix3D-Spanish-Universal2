#import <Foundation/Foundation.h>
#import "../src/SMKCheckForUpdates/SMKCheckForUpdates.h"
static int done, ok;
static void cb(CFNotificationCenterRef c, void *o, CFStringRef n, const void *obj, CFDictionaryRef info)
{
    if (CFStringCompare(n, kCFUCheckForUpdatesCompletedNotificationName, 0) == 0 && info && [[(NSDictionary *)info objectForKey:@"Version"] isEqual:@"9.9"]) ok = 1;
    if (CFStringCompare(n, kCFUCheckForUpdatesCompletedNotificationName, 0) == 0 || CFStringCompare(n, kCFUCheckForUpdatesFailedNotificationName, 0) == 0) done = 1;
}
int main(int argc, char **argv)
{
    @autoreleasepool {
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), NULL, cb, NULL, CFSTR("probe"), CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), NULL, cb, kCFUCheckForUpdatesCompletedNotificationName, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), NULL, cb, kCFUCheckForUpdatesFailedNotificationName, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        CFUCheckForUpdates((CFStringRef)[[NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]] absoluteString], CFSTR("kp3d-test"));
        for (int i = 0; i < 100 && !done; i++) [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
        printf(ok ? "all passed\n" : "FAIL done=%d\n", done);
        return !ok;
    }
}
