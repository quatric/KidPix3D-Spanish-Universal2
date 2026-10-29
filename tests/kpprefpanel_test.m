#import <Cocoa/Cocoa.h>
#import "../src/App/KPPrefPanel.h"
#import "../src/App/KPPreferences.h"

static int fails;
#define CHECK(c, m) do { if (!(c)) { fails++; puts("FAIL " m); } } while (0)

static NSButton *Box(int tag, NSControlStateValue st)
{
    NSButton *b = [NSButton checkboxWithTitle:@"x" target:nil action:NULL];
    b.tag = tag; b.state = st;
    return b;
}

int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        [KPPreferences resetAll];
        NSView *page = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
        NSButton *hints = Box(401, NSControlStateValueOn), *ah = Box(402, NSControlStateValueOn), *snd = Box(404, NSControlStateValueOn), *d5 = Box(405, NSControlStateValueOn);
        NSTextField *interval = [NSTextField textFieldWithString:@"3"]; interval.tag = 305;
        NSStepper *step = [[NSStepper alloc] init]; step.tag = 307; step.minValue = 1; step.maxValue = 10; step.increment = 1;
        NSPopUpButton *credits = [[NSPopUpButton alloc] init]; credits.tag = 308;
        for (int i = 0; i < 3; i++) { [credits addItemWithTitle:[NSString stringWithFormat:@"c%d", i]]; [credits.lastItem setTag:i]; }
        NSTextField *author = [NSTextField textFieldWithString:@""]; author.tag = 309;
        for (NSView *v in @[hints, ah, snd, d5, interval, step, credits, author]) [page addSubview:v];
        KPPrefPanel *p = [[KPPrefPanel alloc] initWithPreferencesView:page];

        CHECK([[p toolbarItemIdentifiers] count] == 4, "four pages");

        // simple checkbox
        NSButton *tools = Box(101, NSControlStateValueOff);
        [p onChangeToolSounds:tools];
        CHECK(![KPPreferences boolForTag:101], "tool sounds off stored");
        tools.state = NSControlStateValueOn; [p onChangeToolSounds:tools];
        CHECK([KPPreferences boolForTag:101], "tool sounds on stored");

        // popup index with the 31 -> 30 quirk
        NSPopUpButton *tr = [[NSPopUpButton alloc] init]; tr.tag = 302;
        for (int i = 0; i < 33; i++) [tr addItemWithTitle:[NSString stringWithFormat:@"t%d", i]];
        [tr selectItemAtIndex:31]; [p onChangeTransition:tr];
        CHECK([KPPreferences integerForTag:302] == 30, "31 stored as 30");
        [tr selectItemAtIndex:5]; [p onChangeTransition:tr];
        CHECK([KPPreferences integerForTag:302] == 5, "index stored");

        // credits type enables the author field only for item 2
        [credits selectItemAtIndex:0]; [p onChangeCreditsType:credits];
        CHECK(!author.isEnabled, "author disabled");
        [credits selectItemAtIndex:2]; [p onChangeCreditsType:credits];
        CHECK(author.isEnabled, "author enabled for type 2");
        author.stringValue = @"Sam"; author.tag = 309; [p onChangeAutorName:author];
        CHECK([[KPPreferences stringForTag:309] isEqual:@"Sam"], "author name stored");

        // interval clamps to the stepper's range and keeps field and stepper together
        interval.doubleValue = 99; [p onChangeSlideShowInterval:interval];
        CHECK(interval.doubleValue == 10 && step.doubleValue == 10 && [KPPreferences doubleForTag:305] == 10, "interval clamped high");
        interval.stringValue = @""; [p onChangeSlideShowInterval:interval];
        CHECK(interval.doubleValue == 1, "empty goes to the minimum");
        step.doubleValue = 4; [p onChangeSlideShowInterval:step];
        CHECK(interval.doubleValue == 4, "stepper drives the field");

        // help dependencies
        ah.enabled = YES; d5.enabled = YES;
        hints.state = NSControlStateValueOff; [p onChangeHints:hints];
        CHECK(!ah.isEnabled, "hints off disables the follow-on");
        snd.state = NSControlStateValueOn;
        [p onChangeAutoHelpHints:({ NSButton *b = Box(403, NSControlStateValueOff); b; })];
        CHECK(!snd.isEnabled && !d5.isEnabled, "auto help hints off disables sound and delay");

        // update radios: tags 501/502 are the updater's, which the shell doesn't offer, so nothing is stored
        NSButton *u1 = Box(501, NSControlStateValueOn);
        [p onChangeUpdates:u1];
        CHECK([KPPreferences nameForTag:501] == nil && [KPPreferences nameForTag:502] == nil, "updater tags are not preference tags");
        [KPPreferences resetAll];
    }
    puts(fails ? "kpprefpanel FAILED" : "kpprefpanel: all passed");
    return fails != 0;
}
