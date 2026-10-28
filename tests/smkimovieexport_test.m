#import "../src/SMKiMovieExport/SMKiMovieExport.h"

static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

int main(void)
{
    @autoreleasepool {
        // Without a strings table the key itself comes back, so the keywords are the keys.
        iMovieFileAccessor *a = [[iMovieFileAccessor alloc] init];
        CHECK([[a videoStandardForID:1] isEqualToString:@"VideoStandardNTSC"]);
        CHECK([[a videoStandardForID:2] isEqualToString:@"VideoStandardPAL"]);
        CHECK([[a videoStandardForID:100] isEqualToString:@"VideoStandardiPod"]);
        CHECK([a videoStandardForID:0] == nil);
        CHECK([[a iMovieHDVideoStandardForID:2] isEqualToString:@"iMovieHD_VideoStandardPAL"]);
        for (int id_ = 1; id_ <= 100; id_ = id_ == 2 ? 100 : id_ + 1)
            CHECK([a idForVideoStandard:[a videoStandardForID:id_]] == id_);
        CHECK([a idForVideoStandard:nil] == 0);
        BOOL raised = NO;
        @try { [a videoStandardForID:7]; } @catch (NSException *e) { raised = YES; CHECK([[e reason] hasPrefix:@"error -8885 in iMovieFileAccessor"]); }
        CHECK(raised);
        raised = NO;
        @try { [a idForVideoStandard:@"bogus"]; } @catch (NSException *e) { raised = YES; }
        CHECK(raised);
        CHECK([iMovieKeywordTranslator sharedTranslator] == [iMovieKeywordTranslator sharedTranslator]);
        CHECK([[iMovieProcessStringManager humanReadableDescriptionForProcess:1 withName:@"clip" notification:0] isEqualToString:@"Creation of track clip"]);
        CHECK([[iMovieProcessStringManager humanReadableDescriptionForProcess:3 withName:@"f" notification:0] isEqualToString:@"Moving f to descination"]);
        CHECK([iMovieProcessStringManager humanReadableDescriptionForProcess:9 withName:@"f" notification:0] == nil);
        printf(fails ? "%d failures\n" : "all passed\n", fails);
    }
    return fails != 0;
}
