// The preferences of the original's panel (RPrefPanelWindowController, preferencesInspector.plist and preferencesTags.plist in en.lproj): five
// pages, General, Drawing, Slide Show, Help and Updates, each setting stored under a numbered tag. The tags and their names are the original's;
// the values live in NSUserDefaults under "KPPref<tag>". The shell has no updater, so the Updates page (501, 502) is not offered.
#import <Foundation/Foundation.h>

enum {
    KPPrefLastPage = 1,
    KPPrefMenuBarHiding = 101, KPPrefDefaultFontName = 102, KPPrefDefaultFontSize = 103, KPPrefSkipStartupMovie = 104, KPPrefLoginless = 105,
    KPPrefToolSounds = 201, KPPrefPlayAddedSounds = 202, KPPrefReadAloud = 203, KPPrefNewDocOnFirehose = 204,
    KPPrefSlideShowSounds = 301, KPPrefSlideShowReadAloud = 302, KPPrefTransition = 303, KPPrefTransitionSound = 304, KPPrefSlideInterval = 305,
    KPPrefBackgroundColor = 306, KPPrefCreditsType = 308, KPPrefAuthorName = 309,
    KPPrefCoachingHints = 401, KPPrefCoachingDelay = 402, KPPrefAutoHelpHints = 403, KPPrefAutoHelpSpeaking = 404, KPPrefAutoHelpDelay = 405,
    KPPrefReadAloudAlerts = 406, KPPrefDefaultVoice = 407
};

@interface KPPreferences : NSObject
// The tags of the pages, in the original's order: [1xx General, 2xx Drawing, 3xx Slide Show, 4xx Help].
+ (NSArray *)pageNames;                         // @"General", @"Drawing", @"Slide Show", @"Help"
+ (NSArray *)tagsOfPage:(NSInteger)page;        // the NSNumber tags of a page
+ (NSString *)nameForTag:(int)tag;              // the original's name ("Tool Sounds"), nil for a tag it does not have
+ (id)defaultForTag:(int)tag;                   // NSNumber (BOOL, integer or double), NSString, or an NSArray of red, green and blue (0 to 1) for the colour
+ (id)valueForTag:(int)tag;                     // the stored value, else the default
+ (void)setValue:(id)value forTag:(int)tag;
+ (BOOL)boolForTag:(int)tag;
+ (double)doubleForTag:(int)tag;
+ (NSInteger)integerForTag:(int)tag;
+ (NSString *)stringForTag:(int)tag;
+ (void)resetAll;                               // forgets every stored value
@end
