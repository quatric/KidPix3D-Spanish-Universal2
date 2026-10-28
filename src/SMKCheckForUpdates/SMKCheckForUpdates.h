#import <CoreFoundation/CoreFoundation.h>

#ifdef __cplusplus
extern "C" {
#endif

extern CFStringRef kCFUCheckForUpdatesStartedNotificationName;
extern CFStringRef kCFUCheckForUpdatesCompletedNotificationName;
extern CFStringRef kCFUCheckForUpdatesFailedNotificationName;
extern CFStringRef kCFUCheckForUpdatesTerminatedNotificationName;

// Fetches the property list at aURL. The notifications are posted on the
// distributed notification center with anObject as their object; the
// completed one carries the downloaded dictionary as its user info.
void CFUCheckForUpdates(CFStringRef aURL, CFStringRef anObject);
void CFUTerminateCheckForUpdates(void);

#ifdef __cplusplus
}
#endif
