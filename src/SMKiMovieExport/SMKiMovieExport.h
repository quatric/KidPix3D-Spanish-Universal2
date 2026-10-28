#import <Foundation/Foundation.h>

enum { iMovieVideoStandardNone = 0, iMovieVideoStandardNTSC = 1, iMovieVideoStandardPAL = 2, iMovieVideoStandardiPod = 100 };

// Looks keywords up in a bundle's strings table.
@interface iMovieKeywordTranslator : NSObject {
    NSBundle *_bundle;
    NSString *_keywordTable;
}
+ (iMovieKeywordTranslator *)sharedTranslator; // table "iMovieProject" of the bundle
- (id)initWithBundle:(NSBundle *)bundle keywordTable:(NSString *)table;
- (NSString *)keywordForKey:(NSString *)key;
@end

// Maps between the video standard constants and the keywords of the project files.
@interface iMovieFileAccessor : NSObject {
    iMovieKeywordTranslator *_translator;
}
- (NSString *)keywordForKey:(NSString *)key;
- (int)idForVideoStandard:(NSString *)keyword;
- (NSString *)videoStandardForID:(int)standardID;
- (NSString *)iMovieHDVideoStandardForID:(int)standardID;
@end

// The status line of an export step: process 0 and 1 name a track, 2 a project file, 3 a move.
@interface iMovieProcessStringManager : NSObject
+ (NSString *)humanReadableDescriptionForProcess:(int)process withName:(NSString *)name notification:(int)notification;
@end
