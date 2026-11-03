#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include "../src/App/KPSlideShow.h"
#import "../src/App/KPSlideShowView.h"
#include <math.h>
#include "../src/QuickDraw/QDMovie.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)

static CGImageRef Solid(size_t w, size_t h, double r, double g, double b)
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(NULL, w, h, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextSetRGBFillColor(cx, r, g, b, 1);
    CGContextFillRect(cx, CGRectMake(0, 0, w, h));
    CGImageRef image = CGBitmapContextCreateImage(cx);
    CGContextRelease(cx);
    return image;
}

static void Pixel(CGImageRef image, size_t x, size_t y, uint8_t out[4])
{
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef cx = CGBitmapContextCreate(out, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(cx, CGRectMake(-(double)x, -((double)CGImageGetHeight(image) - 1 - (double)y), (double)CGImageGetWidth(image), (double)CGImageGetHeight(image)), image);
    CGContextRelease(cx);
}

int main(void)
{
    @autoreleasepool {
        NSString *dir = NSTemporaryDirectory();
        KPSlideShow *show = [[[KPSlideShow alloc] init] autorelease];
        CGImageRef red = Solid(64, 48, 1, 0, 0), green = Solid(64, 48, 0, 1, 0), blue = Solid(32, 48, 0, 0, 1);
        CHECK(show.count == 0 && ![show addPage:NULL seconds:1] && ![show saveToPath:[dir stringByAppendingPathComponent:@"empty.ksd"]] && ![show exportMovieToPath:[dir stringByAppendingPathComponent:@"e.mov"] reduced:NO]);
        CHECK([show addPage:red seconds:1] && [show addPage:green seconds:2] && [show addPage:blue seconds:0.1]);
        {   // registry form: XML plus a folder of page PNGs, read back with times and the transition name
            NSString *reg = [dir stringByAppendingPathComponent:@"reg-test.xml"];
            CHECK([show saveRegistryToPath:reg transitionName:@"Fade"]);
            NSString *xml = [NSString stringWithContentsOfFile:reg encoding:NSUTF8StringEncoding error:NULL];
            CHECK([xml containsString:@"<formatVersion>65537</formatVersion>"] && [xml containsString:@"<advanceTime>2</advanceTime>"] && [xml containsString:@"<slides>"]);
            NSString *tn = nil;
            KPSlideShow *back = [KPSlideShow slideShowFromRegistryAtPath:reg transitionName:&tn];
            CHECK(back && back.count == 3 && [back secondsAtIndex:1] == 2 && [back secondsAtIndex:2] == 0.5 && [tn isEqualToString:@"Fade"]);
            uint8_t px[4];
            if (back) { Pixel([back pageAtIndex:1], 5, 5, px); CHECK(px[1] > 200 && px[0] < 50); }
            CHECK(![KPSlideShow slideShowFromRegistryAtPath:[dir stringByAppendingPathComponent:@"nonexistent.xml"] transitionName:NULL]);
            [[NSFileManager defaultManager] removeItemAtPath:reg error:NULL];
            [[NSFileManager defaultManager] removeItemAtPath:[dir stringByAppendingPathComponent:@"reg-test Pages"] error:NULL];
        }
        CHECK(show.count == 3 && [show secondsAtIndex:2] == 0.5 && [show secondsAtIndex:1] == 2 && fabs(show.totalSeconds - 3.5) < 1e-9);      // clamped to 0.5
        CHECK([show setSeconds:500 atIndex:2] && [show secondsAtIndex:2] == 60 && [show setSeconds:1 atIndex:2] && ![show setSeconds:1 atIndex:3]);
        CHECK([show setSecondsForAllSlides:4] && [show secondsAtIndex:0] == 4 && [show secondsAtIndex:2] == 4 && [show setSecondsForAllSlides:1] && [show secondsAtIndex:1] == 1);
        CHECK(![[[[KPSlideShow alloc] init] autorelease] setSecondsForAllSlides:2]);
        CHECK([show setSeconds:2 atIndex:1]);                                               // restores the times the checks below expect
        {   // the list drag: dropping slide 0 before slide 3 (the end) or before slide 2 puts it where the drop was
            CGImageRef p0 = [show pageAtIndex:0], p1 = [show pageAtIndex:1], p2 = [show pageAtIndex:2];
            CHECK([show movePage:0 before:3] && [show pageAtIndex:2] == p0 && [show pageAtIndex:0] == p1 && [show pageAtIndex:1] == p2);
            CHECK([show movePage:2 before:0] && [show pageAtIndex:0] == p0 && [show movePage:0 before:1] && [show pageAtIndex:0] == p0);   // before itself or the next: no change
            CHECK([show pageAtIndex:1] == p1 && [show pageAtIndex:2] == p2 && ![show movePage:5 before:0] && ![show movePage:0 before:9]);
        }
        CHECK([show movePageFromIndex:2 toIndex:0] && [show pageAtIndex:0] == blue && [show pageAtIndex:2] == green && ![show movePageFromIndex:5 toIndex:0]);
        CHECK([show insertPage:red seconds:1 atIndex:1] && show.count == 4 && ![show insertPage:red seconds:1 atIndex:9]);
        CHECK([show removePageAtIndex:1] && show.count == 3 && ![show removePageAtIndex:3] && [show pageAtIndex:9] == NULL && [show secondsAtIndex:9] == 0);
        // saved and opened: the pages' pixels and times
        NSString *file = [dir stringByAppendingPathComponent:@"show_test.ksd"];
        CHECK([show saveToPath:file]);
        KPSlideShow *back = [KPSlideShow slideShowAtPath:file];
        CHECK(back && back.count == 3 && fabs([back secondsAtIndex:0] - 1) < 0.001 && fabs([back secondsAtIndex:2] - 2) < 0.001);
        uint8_t px[4];
        Pixel([back pageAtIndex:0], 5, 5, px);
        CHECK(px[2] > 240 && px[0] < 20);                      // the first page is blue
        Pixel([back pageAtIndex:1], 5, 5, px);
        CHECK(px[0] > 240 && px[2] < 20);                      // then red
        CHECK([back transitionAtIndex:1] == KPSlideShowsTransition && [back transitionAtIndex:9] == KPSlideShowsTransition);   // no kTRN: every slide the show's
        // a slide's own transition: set, undone, saved and opened, and what the player plays out of the slide before it
        CHECK([show setTransition:KPTransitionWindmill atIndex:1] && [show transitionAtIndex:1] == KPTransitionWindmill && [show transitionAtIndex:2] == KPSlideShowsTransition);
        CHECK(![show setTransition:99 atIndex:1] && ![show setTransition:KPTransitionFade atIndex:3] && [show setTransition:KPSlideNoTransition atIndex:2]);
        CHECK([show undo] && [show transitionAtIndex:2] == KPSlideShowsTransition && [show redo] && [show transitionAtIndex:2] == KPSlideNoTransition);
        CHECK([show saveToPath:file]);
        back = [KPSlideShow slideShowAtPath:file];
        CHECK(back && [back transitionAtIndex:0] == KPSlideShowsTransition && [back transitionAtIndex:1] == KPTransitionWindmill && [back transitionAtIndex:2] == KPSlideNoTransition && !back.canUndo);
        {
            KPSlideShowView *player = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 64, 48) slideShow:back] autorelease];
            player.transition = KPTransitionWipeRight;
            CHECK(player.currentTransition == KPTransitionWindmill);              // out of slide 0 into slide 1: slide 1's own
            [player nextSlide];
            CHECK(player.currentTransition == KPTransitionFade);                  // into slide 2, No Transition: the shortest cut
            [player nextSlide];
            CHECK(player.currentTransition == KPTransitionWipeRight || back.count < 3);   // the last slide: nothing comes after unless it loops
        }
        {
            NSString *reg = [dir stringByAppendingPathComponent:@"show_own.xml"], *tn = nil;
            CHECK([show saveRegistryToPath:reg transitionName:@"Fade"]);
            KPSlideShow *xmlBack = [KPSlideShow slideShowFromRegistryAtPath:reg transitionName:&tn];
            CHECK(xmlBack && [tn isEqualToString:@"Fade"] && [xmlBack transitionAtIndex:1] == KPTransitionWindmill && [xmlBack transitionAtIndex:2] == KPSlideShowsTransition);
            [[NSFileManager defaultManager] removeItemAtPath:reg error:nil];
            [[NSFileManager defaultManager] removeItemAtPath:[dir stringByAppendingPathComponent:@"show_own Pages"] error:nil];
        }
        CHECK([show setTransitionForAllSlides:KPSlideShowsTransition] && [show transitionAtIndex:1] == KPSlideShowsTransition && [show undo] && [show transitionAtIndex:1] == KPTransitionWindmill);
        CHECK([show setTransitionForAllSlides:KPSlideShowsTransition]);      // back to the show's for the checks below
        // how each slide gives way: by its time, a click, a key, its sound's end; saved and opened, and how long the player keeps it
        KPSlideShow *paced = [[[KPSlideShow alloc] init] autorelease];
        NSString *pacedFile = [dir stringByAppendingPathComponent:@"show_paced.ksd"];
        CHECK([paced addPage:red seconds:2] && [paced addPage:green seconds:3] && [paced addPage:blue seconds:2]);
        CHECK([paced advanceAtIndex:0] == KPSlideAdvanceTimer && [paced setAdvance:KPSlideAdvanceClick atIndex:0] && [paced setAdvance:KPSlideAdvanceSound atIndex:1] && ![paced setAdvance:9 atIndex:1] && ![paced setAdvance:KPSlideAdvanceKey atIndex:3]);
        {
            int16_t tone[22050] = {0};
            CHECK([paced setSoundSamples:tone count:22050 rate:22050 atIndex:1] && fabs([paced soundSecondsAtIndex:1] - 1) < 1e-6 && [paced soundSecondsAtIndex:2] == 0);
            CHECK([paced saveToPath:pacedFile]);
            KPSlideShow *ways = [KPSlideShow slideShowAtPath:pacedFile];
            CHECK(ways && [ways advanceAtIndex:0] == KPSlideAdvanceClick && [ways advanceAtIndex:1] == KPSlideAdvanceSound && [ways advanceAtIndex:2] == KPSlideAdvanceTimer);
            KPSlideShowView *player = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 64, 48) slideShow:ways] autorelease];
            player.soundEnabled = NO;      // no sound out of the test; a slide waiting for its sound then keeps its time
            CHECK(player.currentAdvance == KPSlideAdvanceClick && isinf(player.slideLength));
            [player tickBy:30];
            CHECK(player.currentIndex == 0);                                    // a slide waiting for a click does not move on by itself
            [player nextSlide];
            CHECK(player.currentAdvance == KPSlideAdvanceSound && fabs(player.slideLength - [ways secondsAtIndex:1]) < 1e-9);
            player.soundEnabled = YES;
            CHECK(fabs(player.slideLength - 1) < 1e-6);                         // its sound's length with sounds on
            player.soundEnabled = NO;
            [player tickBy:[ways secondsAtIndex:1] + 0.01];
            CHECK(player.currentIndex == 2 && player.currentAdvance == KPSlideAdvanceTimer);
            player.manualAdvance = YES;
            CHECK(isinf(player.slideLength));                                   // Click to Advance: every slide waits
        }
        {   // a slide's own audio options: its Play Sound decides, whatever the show's
            CHECK([paced audioAtIndex:1] == KPSlideShowsAudio && [paced setAudio:KPSlideAudioSound atIndex:1] && [paced setAudio:KPSlideAudioText atIndex:2] && ![paced setAudio:9 atIndex:1] && ![paced setAudio:0 atIndex:3]);
            CHECK([paced saveToPath:pacedFile]);
            KPSlideShow *heard = [KPSlideShow slideShowAtPath:pacedFile];
            CHECK(heard && [heard audioAtIndex:0] == KPSlideShowsAudio && [heard audioAtIndex:1] == KPSlideAudioSound && [heard audioAtIndex:2] == KPSlideAudioText);
            KPSlideShowView *player = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 64, 48) slideShow:heard] autorelease];
            player.soundEnabled = NO;
            [player nextSlide];      // slide 1 waits for its sound and plays it though the show's sounds are off
            CHECK(fabs(player.slideLength - 1) < 1e-6 && player.lastSoundIndex == 1);
            [player stop];
            CHECK([heard setAudio:0 atIndex:1] && fabs(player.slideLength - [heard secondsAtIndex:1]) < 1e-9);   // its sound off: its seconds
            CHECK([paced setAudioForAllSlides:KPSlideShowsAudio] && [paced audioAtIndex:2] == KPSlideShowsAudio && [paced undo] && [paced audioAtIndex:2] == KPSlideAudioText);
        }
        {   // names, kept in the file and the registry; a new picture for a slide keeps everything else
            CHECK([paced nameAtIndex:0] == nil && [paced setName:@"Our Trip" atIndex:0] && [paced setName:@"Café ☀︎" atIndex:2] && ![paced setName:@"x" atIndex:3]);
            CHECK([paced setTransition:KPTransitionWindmill atIndex:1] && [paced replacePageAtIndex:1 withImage:red] && [paced pageAtIndex:1] == red);
            CHECK([paced transitionAtIndex:1] == KPTransitionWindmill && [paced advanceAtIndex:1] == KPSlideAdvanceSound && [paced hasSoundAtIndex:1] && [paced secondsAtIndex:1] == 3);
            CHECK(![paced replacePageAtIndex:3 withImage:red] && ![paced replacePageAtIndex:0 withImage:NULL]);
            CHECK([paced undo] && [paced pageAtIndex:1] == green && [paced redo] && [paced pageAtIndex:1] == red);
            CHECK([paced transitionSoundAtIndex:1] == KPSlideShowsTransitionSound && [paced setTransitionSound:7 atIndex:1] && [paced setTransitionSound:KPSlideNoSound atIndex:2] && ![paced setTransitionSound:30 atIndex:1] && ![paced setTransitionSound:-4 atIndex:1]);
            CHECK([paced saveToPath:pacedFile]);
            KPSlideShow *named = [KPSlideShow slideShowAtPath:pacedFile];
            CHECK(named && [[named nameAtIndex:0] isEqualToString:@"Our Trip"] && [named nameAtIndex:1] == nil && [[named nameAtIndex:2] isEqualToString:@"Café ☀︎"]);
            CHECK([named transitionSoundAtIndex:0] == KPSlideShowsTransitionSound && [named transitionSoundAtIndex:1] == 7 && [named transitionSoundAtIndex:2] == KPSlideNoSound);
            CHECK([named setTransitionForAllSlides:KPSlideShowsTransition] && [named transitionSoundAtIndex:1] == KPSlideShowsTransitionSound);   // the sounds go with the transitions
            NSString *reg = [dir stringByAppendingPathComponent:@"show_named.xml"];
            CHECK([paced saveRegistryToPath:reg transitionName:@"Fade"]);
            KPSlideShow *xmlNamed = [KPSlideShow slideShowFromRegistryAtPath:reg transitionName:NULL];
            CHECK(xmlNamed && [[xmlNamed nameAtIndex:0] isEqualToString:@"Our Trip"] && [xmlNamed nameAtIndex:1] == nil);
            [[NSFileManager defaultManager] removeItemAtPath:reg error:nil];
            [[NSFileManager defaultManager] removeItemAtPath:[dir stringByAppendingPathComponent:@"show_named Pages"] error:nil];
        }
        {   // blank slides: the holders between a picture put past the last and the slides before it; saved, skipped in play, export and print
            KPSlideShow *gaps = [[[KPSlideShow alloc] init] autorelease];
            CHECK([gaps addPage:red seconds:1] && [gaps addPage:green seconds:2 atHolder:3] && gaps.count == 4);
            CHECK(![gaps isBlankAtIndex:0] && [gaps isBlankAtIndex:1] && [gaps isBlankAtIndex:2] && ![gaps isBlankAtIndex:3] && ![gaps isBlankAtIndex:4]);
            CHECK([gaps pageAtIndex:1] == NULL && [gaps secondsAtIndex:1] == 0 && ![gaps setSeconds:4 atIndex:1] && fabs([gaps totalSeconds] - 3) < 1e-9);
            CHECK([gaps undo] && gaps.count == 1 && [gaps redo] && gaps.count == 4);      // one step
            CHECK([gaps addPage:blue seconds:5 atHolder:1] && ![gaps isBlankAtIndex:1] && [gaps secondsAtIndex:1] == 5 && gaps.count == 4);   // into a blank
            CHECK([gaps addPage:blue seconds:1 atHolder:0] && gaps.count == 5 && [gaps pageAtIndex:0] == blue && [gaps isBlankAtIndex:3]);     // before a slide
            KPSlideShow *shown = [gaps slideShowWithoutBlanks];
            CHECK(shown != gaps && shown.count == 4 && [shown pageAtIndex:3] == green && [shown secondsAtIndex:2] == 5 && [[KPSlideShow new] autorelease].slideShowWithoutBlanks.count == 0);
            KPSlideShow *plain = [[[KPSlideShow alloc] init] autorelease];
            [plain addPage:red seconds:1];
            CHECK([plain slideShowWithoutBlanks] == plain);
            NSString *gapFile = [dir stringByAppendingPathComponent:@"show_gaps.ksd"];
            CHECK([gaps setName:@"Last" atIndex:4] && [gaps saveToPath:gapFile]);
            KPSlideShow *gapBack = [KPSlideShow slideShowAtPath:gapFile];
            CHECK(gapBack && gapBack.count == 5 && [gapBack isBlankAtIndex:3] && ![gapBack isBlankAtIndex:2] && [gapBack pageAtIndex:4] && [[gapBack nameAtIndex:4] isEqualToString:@"Last"] && [gapBack secondsAtIndex:4] == 2);
            [[NSFileManager defaultManager] removeItemAtPath:gapFile error:nil];
            NSString *gapReg = [dir stringByAppendingPathComponent:@"show_gaps.xml"];
            CHECK([gaps saveRegistryToPath:gapReg transitionName:@"Fade"]);
            KPSlideShow *gapXML = [KPSlideShow slideShowFromRegistryAtPath:gapReg transitionName:NULL];
            CHECK(gapXML && gapXML.count == 5 && [gapXML isBlankAtIndex:3] && [[gapXML nameAtIndex:4] isEqualToString:@"Last"]);
            [[NSFileManager defaultManager] removeItemAtPath:gapReg error:nil];
            [[NSFileManager defaultManager] removeItemAtPath:[dir stringByAppendingPathComponent:@"show_gaps Pages"] error:nil];
            KPSlideShowView *gv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40) slideShow:gaps] autorelease];
            for (int i = 0; i < 71; i++) [gv tickBy:0.1];                                    // 1 + 1 + 5 seconds
            CHECK(gv.currentIndex == 3 && [gaps pageAtIndex:4] == green);                      // the player's fourth slide is the show's fifth
            NSString *gapMovie = [dir stringByAppendingPathComponent:@"show_gaps.mov"];
            CHECK([gaps exportMovieToPath:gapMovie reduced:YES]);
            [[NSFileManager defaultManager] removeItemAtPath:gapMovie error:nil];
            CHECK([gaps removePageAtIndex:4] && gaps.count == 3);                              // the blank left at the end goes too
            CHECK([gaps addPage:green seconds:1 atHolder:6] && [gaps movePageFromIndex:6 toIndex:0] && gaps.count == 4);   // moved off the end: no blanks after the last
        }
        {   // a slide's words: kept in the file; read when the slide's Play Text (or the show's) is on; When Text Reading Finishes waits for them
            setenv("KP3D_NOSOUND", "1", 1);
            KPSlideShow *said = [[[KPSlideShow alloc] init] autorelease];
            for (int i = 0; i < 3; i++) [said addPage:(i == 1 ? green : red) seconds:1];
            CHECK([said textAtIndex:0] == nil && [said setText:@"Hello there" atIndex:0] && [said setText:@"Bye" atIndex:1] && ![said setText:@"x" atIndex:3]);
            CHECK([said setText:@"" atIndex:1] && [said textAtIndex:1] == nil && [said setText:@"Bye" atIndex:1]);
            NSString *sayFile = [dir stringByAppendingPathComponent:@"show_said.ksd"];
            CHECK([said saveToPath:sayFile]);
            KPSlideShow *back = [KPSlideShow slideShowAtPath:sayFile];
            CHECK(back && [[back textAtIndex:0] isEqualToString:@"Hello there"] && [[back textAtIndex:1] isEqualToString:@"Bye"] && [back textAtIndex:2] == nil);
            [[NSFileManager defaultManager] removeItemAtPath:sayFile error:nil];
            CHECK([said setAdvance:KPSlideAdvanceText atIndex:0] && [said setAudio:KPSlideAudioText atIndex:0]);
            KPSlideShowView *tv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40) slideShow:said] autorelease];
            tv.textFilter = ^NSString *(NSString *t) { return [t uppercaseString]; };
            [tv start];
            CHECK(tv.textStartCount == 1 && tv.lastTextIndex == 0 && tv.readingText && isinf(tv.slideLength));   // its own Play Text
            [tv tickBy:30];
            CHECK(tv.currentIndex == 0);                                                    // still reading
            [tv textReadingFinished];
            CHECK(!tv.readingText && !isinf(tv.slideLength));
            [tv tickBy:tv.slideLength + 0.01];
            CHECK(tv.currentIndex == 1 && tv.textStartCount == 1);                          // slide 1 keeps the show's audio, which reads nothing
            tv.readsText = YES;
            [tv previousSlide]; [tv nextSlide];
            CHECK(tv.textStartCount == 3 && tv.lastTextIndex == 1 && tv.readingText && !isinf(tv.slideLength));   // the show's Play Text; slide 1 keeps its timer
            [tv stop];
            CHECK([said setAudio:0 atIndex:0]);
            [tv previousSlide];
            CHECK(tv.textStartCount == 3 && !tv.readingText && !isinf(tv.slideLength));    // Play Text off: a text slide keeps its seconds
            unsetenv("KP3D_NOSOUND");
        }
        CHECK([paced setAdvanceForAllSlides:KPSlideAdvanceTimer] && [paced advanceAtIndex:0] == KPSlideAdvanceTimer && [paced undo] && [paced advanceAtIndex:0] == KPSlideAdvanceClick);
        [[NSFileManager defaultManager] removeItemAtPath:pacedFile error:nil];
        CHECK([KPSlideShow slideShowAtPath:@"/nonexistent/x.ksd"] == nil && [KPSlideShow slideShowAtPath:nil] == nil);
        NSString *junk = [dir stringByAppendingPathComponent:@"show_junk.ksd"];
        [@"nope" writeToFile:junk atomically:YES encoding:NSUTF8StringEncoding error:nil];
        CHECK([KPSlideShow slideShowAtPath:junk] == nil);
        // the movie: 1 + 1 + 2 seconds = 4 seconds, 64 x 48 (the narrow blue page centred on white), halved when reduced
        NSString *movie = [dir stringByAppendingPathComponent:@"show_test.mov"];
        CHECK([show exportMovieToPath:movie reduced:NO]);
        QDMovie *m = QDMovieOpenFile([movie fileSystemRepresentation]);
        QDRect nb;
        CHECK(m && abs(QDMovieGetDuration(m) - 2400) <= 60 && QDMovieGetNaturalBounds(m, &nb) == QDMovieNoErr && nb.right - nb.left == 32 && nb.bottom - nb.top == 48);
        if (m) QDMovieDispose(m);
        CHECK([show exportMovieToPath:movie reduced:YES]);
        m = QDMovieOpenFile([movie fileSystemRepresentation]);
        CHECK(m && QDMovieGetNaturalBounds(m, &nb) == QDMovieNoErr && nb.right - nb.left == 16 && nb.bottom - nb.top == 24);
        if (m) QDMovieDispose(m);
        CHECK(![show exportMovieToPath:@"/nonexistent/x/y.mov" reduced:NO] && ![show exportMovieToPath:nil reduced:NO]);
        {   // with a transition: the same total length (the transition frames come out of each slide's time) and a frame in the middle of a
            // wipe shows both slides; bad transition numbers refuse
            KPSlideShow *two = [[[KPSlideShow alloc] init] autorelease];
            CGImageRef r2 = Solid(64, 48, 1, 0, 0), g2 = Solid(64, 48, 0, 1, 0);
            [two addPage:r2 seconds:2]; [two addPage:g2 seconds:2];
            CHECK([two exportMovieToPath:movie reduced:NO transition:KPTransitionWipeRight seconds:1]);
            QDMovie *tm = QDMovieOpenFile([movie fileSystemRepresentation]);
            CHECK(tm && abs(QDMovieGetDuration(tm) - 2400) <= 60);
            if (tm) {
                QDRect tb; QDSetRect(&tb, 0, 0, 64, 48);
                QDGWorld *tw = QDNewGWorld(&tb);
                QDMovieSetGWorld(tm, tw);
                CHECK(QDMovieSetTime(tm, 900) == QDMovieNoErr && QDMovieTask(tm) == QDMovieNoErr);                 // 1.5 s: half way through slide 1's wipe
                uint32_t leftPx = *QDPixelAddr(QDGetGWorldPixMap(tw), 8, 24), rightPx = *QDPixelAddr(QDGetGWorldPixMap(tw), 58, 24);
                CHECK(((leftPx >> 8) & 0xff) > 200 && ((leftPx >> 16) & 0xff) < 0x50);   // H.264 colour tolerance                               // green on the wiped left
                CHECK(((rightPx >> 16) & 0xff) > 200 && ((rightPx >> 8) & 0xff) < 0x50);                             // red still on the right
                CHECK(QDMovieSetTime(tm, 300) == QDMovieNoErr && QDMovieTask(tm) == QDMovieNoErr);
                uint32_t holdPx = *QDPixelAddr(QDGetGWorldPixMap(tw), 32, 24);
                CHECK(((holdPx >> 16) & 0xff) > 200 && ((holdPx >> 8) & 0xff) < 0x50);                               // 0.5 s in: slide 1 held, red
                QDDisposeGWorld(tw);
                QDMovieDispose(tm);
            }
            CHECK(![two exportMovieToPath:movie reduced:NO transition:99 seconds:0.5] && ![two exportMovieToPath:movie reduced:NO transition:-1 seconds:0.5]);
            CHECK([two exportMovieToPath:movie reduced:NO transition:KPTransitionFade seconds:0] && [two exportMovieToPath:movie reduced:YES transition:KPTransitionVanish seconds:0.5]);   // 0 seconds cuts
            CGImageRelease(r2); CGImageRelease(g2);
        }
        {   // playback: slide times, the crossfade in the last 0.4 s, the end, looping, keys, pausing and what is drawn
            KPSlideShow *three = [[[KPSlideShow alloc] init] autorelease];
            CGImageRef a = Solid(40, 40, 1, 0, 0), b = Solid(40, 40, 0, 0, 1), c = Solid(40, 40, 0, 1, 0);
            [three addPage:a seconds:1]; [three addPage:b seconds:1]; [three addPage:c seconds:1];
            {   // undo and redo of the list: each edit is a step, a new edit clears redo, loading is not an edit
                KPSlideShow *u = [[[KPSlideShow alloc] init] autorelease];
                CGImageRef r = Solid(8, 8, 1, 0, 0), g = Solid(8, 8, 0, 1, 0);
                CHECK(!u.canUndo && ![u undo] && ![u redo]);
                [u addPage:r seconds:2]; [u addPage:g seconds:3];
                [u setSecondsForAllSlides:9];                       // one step for all the slides
                CHECK([u secondsAtIndex:0] == 9 && [u secondsAtIndex:1] == 9);
                CHECK([u undo] && [u secondsAtIndex:0] == 2 && [u secondsAtIndex:1] == 3 && u.canRedo);
                CHECK([u undo] && u.count == 1 && [u undo] && u.count == 0 && !u.canUndo);
                CHECK([u redo] && [u redo] && u.count == 2 && [u pageAtIndex:1] == g && [u redo] && [u secondsAtIndex:1] == 9 && !u.canRedo);
                [u undo]; [u movePageFromIndex:0 toIndex:1];        // a new edit forgets redo
                CHECK(!u.canRedo && [u pageAtIndex:0] == g);
                CHECK([u undo] && [u pageAtIndex:0] == r);
                [u removePageAtIndex:0];
                CHECK([u undo] && u.count == 2 && CGImageGetWidth([u pageAtIndex:0]) == 8);   // the removed image is still alive
                for (int i = 0; i < 30; i++) [u setSeconds:1 + i atIndex:0];
                int steps = 0; while ([u undo]) steps++;
                CHECK(steps == 20);
                CGImageRelease(r); CGImageRelease(g);
            }
            {   // printing: one page per slide, page n below page n - 1, each slide fitted and centred
                KPSlideShowPrintView *pr = [[[KPSlideShowPrintView alloc] initWithSlideShow:three pageSize:NSMakeSize(100, 200)] autorelease];
                NSRange range = NSMakeRange(0, 0);
                CHECK(pr.pageCount == 3 && [pr knowsPageRange:&range] && range.location == 1 && range.length == 3);
                CHECK(NSEqualRects([pr rectForPage:2], NSMakeRect(0, 200, 100, 200)) && pr.frame.size.height == 600);
                NSBitmapImageRep *rep = [pr bitmapImageRepForCachingDisplayInRect:pr.bounds];
                [pr cacheDisplayInRect:pr.bounds toBitmapImageRep:rep];
                // a 40 x 40 slide in a 100 x 200 page is scaled to 100 x 100 and centred: red on page 1, blue on page 2, white above it
                NSColor *p1 = [rep colorAtX:50 y:100], *p2 = [rep colorAtX:50 y:300], *gap = [rep colorAtX:50 y:20];
                CHECK([p1 redComponent] > 0.9 && [p1 blueComponent] < 0.1 && [p2 blueComponent] > 0.9 && [p2 redComponent] < 0.1);
                CHECK([gap alphaComponent] < 0.1 || [gap redComponent] > 0.9);
            }
            KPSlideShowView *pv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40) slideShow:three] autorelease];
            __block int stopped = 0;
            pv.stopHandler = ^{ stopped++; };
            {   // manual advance: the times do not run, a click goes to the next slide and a click on the last one ends the show
                pv.manualAdvance = YES;
                [pv tickBy:5];
                CHECK(pv.currentIndex == 0 && !pv.finished);
                NSEvent *click = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(5, 5) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:1];
                [pv mouseDown:click]; [pv mouseDown:click];
                CHECK(pv.currentIndex == 2 && !pv.finished && stopped == 0);
                [pv mouseDown:click];
                CHECK(pv.finished && stopped == 1);
                stopped = 0;
                pv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40) slideShow:three] autorelease];
                pv.stopHandler = ^{ stopped++; };
            }
            __block int announced = 0; __block NSUInteger announcedFrom = 99;
            pv.transitionHandler = ^(KPTransition kind, NSUInteger from) { announced++; announcedFrom = from; };
            CHECK(pv.currentIndex == 0 && pv.fade == 0 && !pv.finished);
            [pv tickBy:0.5];
            CHECK(pv.currentIndex == 0 && fabs(pv.slideElapsed - 0.5) < 1e-9 && pv.fade == 0);
            [pv tickBy:0.5];                                                                // 1.0: on to slide 2
            CHECK(pv.currentIndex == 1 && fabs(pv.slideElapsed) < 1e-9);
            CHECK(announced == 1 && announcedFrom == 0);                                    // the 0.5 s step reached the end of slide 1, so its transition was announced
            [pv tickBy:0.8];                                                                // 0.2 s left of 0.4: half faded
            CHECK(fabs(pv.fade - 0.5) < 1e-6);
            [pv tickBy:0.01];
            CHECK(announced == 2 && announcedFrom == 1);                                    // slide 2's transition is announced once, as it starts
            NSBitmapImageRep *rep = [pv bitmapImageRepForCachingDisplayInRect:[pv bounds]];
            [pv cacheDisplayInRect:[pv bounds] toBitmapImageRep:rep];
            NSColor *mid = [rep colorAtX:40 y:20];                                          // blue and green half and half over black
            CHECK(fabs([mid blueComponent] - 0.5) < 0.1 && fabs([mid greenComponent] - 0.5) < 0.1 && [mid redComponent] < 0.1);
            CHECK([[rep colorAtX:2 y:20] blueComponent] < 0.05);                           // the letterbox stays black
            [pv tickBy:5];                                                                  // past the end: stays on the last slide, finished, stop handler once
            CHECK(pv.finished && pv.currentIndex == 2 && stopped == 1 && pv.fade == 0);
            [pv tickBy:1]; [pv nextSlide];
            CHECK(pv.currentIndex == 2 && stopped == 1);
            KPSlideShowView *lv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40) slideShow:three] autorelease];
            lv.loops = YES;
            [lv tickBy:3.5];
            CHECK(!lv.finished && lv.currentIndex == 0 && fabs(lv.slideElapsed - 0.5) < 1e-9);   // round again
            [lv tickBy:0.7];                                                                // 1.2 in slide 0: into slide 1, and the last 0.4 of slide 2 fades into slide 0 when it comes
            CHECK(lv.currentIndex == 1);
            [lv previousSlide]; [lv previousSlide];
            CHECK(lv.currentIndex == 2);                                                    // loops back past the first
            lv.paused = YES;
            [lv tickBy:10];
            CHECK(lv.currentIndex == 2 && fabs(lv.slideElapsed) < 1e-9);                    // paused: no time passes
            lv.paused = NO;
            [lv nextSlide];
            CHECK(lv.currentIndex == 0);
            KPSlideShowView *ev = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40) slideShow:[[[KPSlideShow alloc] init] autorelease]] autorelease];
            [ev tickBy:1];                                                                  // an empty show does nothing
            CHECK(ev.currentIndex == 0 && !ev.finished);
            {   // the player's transitions: WipeRight clears the outgoing slide from the left, so halfway the left half shows the next slide
                KPSlideShowView *wv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40) slideShow:three] autorelease];
                wv.transition = KPTransitionWipeRight;
                wv.transitionSeconds = 1;                                                     // the whole of slide 1
                CHECK(wv.transition == KPTransitionWipeRight && wv.transitionSeconds == 1);
                wv.transitionSeconds = 100;
                CHECK(wv.transitionSeconds == 3);
                wv.transitionSeconds = 1;
                [wv tickBy:0.5];
                CHECK(fabs(wv.fade - 0.5) < 1e-6);
                NSBitmapImageRep *wr = [wv bitmapImageRepForCachingDisplayInRect:[wv bounds]];
                [wv cacheDisplayInRect:[wv bounds] toBitmapImageRep:wr];
                NSColor *left = [wr colorAtX:5 y:20], *right = [wr colorAtX:35 y:20];
                CHECK([left blueComponent] > 0.9 && [left redComponent] < 0.1);               // the next slide (blue) where it was wiped
                CHECK([right redComponent] > 0.9 && [right blueComponent] < 0.1);             // the outgoing slide (red) still on the right
                [wv tickBy:0.45];
                wr = [wv bitmapImageRepForCachingDisplayInRect:[wv bounds]];
                [wv cacheDisplayInRect:[wv bounds] toBitmapImageRep:wr];
                CHECK([[wr colorAtX:35 y:20] blueComponent] > 0.9);                           // nearly done: blue nearly everywhere
                wv.transition = KPTransitionVanish;                                           // the dissolve: a mix of both at the half way point
                KPSlideShowView *dv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40) slideShow:three] autorelease];
                dv.transition = KPTransitionVanish;
                dv.transitionSeconds = 1;
                [dv tickBy:0.5];
                NSBitmapImageRep *dr = [dv bitmapImageRepForCachingDisplayInRect:[dv bounds]];
                [dv cacheDisplayInRect:[dv bounds] toBitmapImageRep:dr];
                int reds = 0, blues = 0;
                for (int y = 0; y < 40; y += 2) for (int x = 0; x < 40; x += 2) { NSColor *p = [dr colorAtX:x y:y]; if ([p redComponent] > 0.9) reds++; if ([p blueComponent] > 0.9) blues++; }
                CHECK(reds > 60 && blues > 60);
            }
            {   // slide sounds: set, replaced, removed; saved and opened; started when their slide comes on; mixed into the movie at the start time
                int16_t tone[800];
                for (int i = 0; i < 800; i++) tone[i] = (int16_t)(8000 * sin(i * 0.3));
                CHECK(![three hasSoundAtIndex:1] && [three setSoundSamples:tone count:800 rate:8000 atIndex:1] && [three hasSoundAtIndex:1] && [three soundRateAtIndex:1] == 8000);
                CHECK([[three soundSamplesAtIndex:1] length] == sizeof tone && ![three setSoundSamples:tone count:800 rate:0 atIndex:1] && ![three setSoundSamples:tone count:800 rate:8000 atIndex:7]);
                CHECK([three setSoundSamples:tone count:400 rate:16000 atIndex:2] && [three setSoundSamples:NULL count:0 rate:0 atIndex:2] && ![three hasSoundAtIndex:2]);
                CHECK(fabs([three startSecondsAtIndex:2] - 2) < 1e-9 && [three startSecondsAtIndex:0] == 0 && [three startSecondsAtIndex:9] == 0);
                CHECK([three setSeconds:3 atIndex:0] && fabs([three startSecondsAtIndex:1] - 3) < 1e-9 && [three hasSoundAtIndex:1]);   // retiming keeps the sound
                [three setSeconds:1 atIndex:0];
                NSString *sf = [dir stringByAppendingPathComponent:@"show_sound.ksd"];
                CHECK([three saveToPath:sf]);
                KPSlideShow *sb = [KPSlideShow slideShowAtPath:sf];
                CHECK(sb && sb.count == 3 && [sb hasSoundAtIndex:1] && ![sb hasSoundAtIndex:0] && ![sb hasSoundAtIndex:2] && [sb soundRateAtIndex:1] == 8000 && [[sb soundSamplesAtIndex:1] isEqualToData:[three soundSamplesAtIndex:1]]);
                KPSlideShowView *sv = [[[KPSlideShowView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40) slideShow:three] autorelease];
                CHECK(sv.soundEnabled && sv.soundStartCount == 0 && sv.lastSoundIndex == -1);
                [sv tickBy:0.5];
                CHECK(sv.soundStartCount == 0);                                              // slide 0 has none
                [sv tickBy:0.6];
                CHECK(sv.soundStartCount == 1 && sv.lastSoundIndex == 1);                    // slide 1 came on
                [sv tickBy:1.0];
                CHECK(sv.soundStartCount == 1);                                              // slide 2 has none
                sv.soundEnabled = NO;
                [sv previousSlide]; [sv nextSlide];
                CHECK(sv.soundStartCount == 1);                                              // off: not started
                sv.soundEnabled = YES;
                [sv previousSlide];
                CHECK(sv.soundStartCount == 2 && sv.lastSoundIndex == 1);
                NSString *sm = [dir stringByAppendingPathComponent:@"show_sound.mov"];
                CHECK([three exportMovieToPath:sm reduced:NO]);
                QDMovie *smv = QDMovieOpenFile([sm fileSystemRepresentation]);
                CHECK(smv && QDMovieTrackCount(smv, QD_FOURCC('v', 'i', 'd', 'e')) == 1 && QDMovieTrackCount(smv, QD_FOURCC('s', 'o', 'u', 'n')) == 1);
                if (smv) QDMovieDispose(smv);
                KPSlideShow *quiet = [[[KPSlideShow alloc] init] autorelease];
                [quiet addPage:a seconds:1];
                CHECK([quiet exportMovieToPath:sm reduced:NO]);
                smv = QDMovieOpenFile([sm fileSystemRepresentation]);
                CHECK(smv && QDMovieTrackCount(smv, QD_FOURCC('s', 'o', 'u', 'n')) == 0);   // no sounds: no sound track
                if (smv) QDMovieDispose(smv);
                for (NSString *f in @[sf, sm]) [[NSFileManager defaultManager] removeItemAtPath:f error:nil];
            }
            CGImageRelease(a); CGImageRelease(b); CGImageRelease(c);
        }
        for (NSString *f in @[file, junk, movie]) [[NSFileManager defaultManager] removeItemAtPath:f error:nil];
        CGImageRelease(red); CGImageRelease(green); CGImageRelease(blue);
    }
    if (fails) { printf("%d failures\n", fails); return 1; }
    printf("all passed\n");
    return 0;
}
