// RPrefPanelWindowController and the RPreferences*Page family: the handlers behind the Preferences panel's controls.
// Each control carries its preference tag (see KPPreferences); a handler reads the control and stores the value for its tag.
#import <Cocoa/Cocoa.h>

@interface KPPrefPanel : NSObject
- (instancetype)initWithPreferencesView:(NSView *)view;     // the page's view; controls are found by tag
- (NSArray *)toolbarItemIdentifiers;                        // the pages: General, Drawing, Slide Show, Help
- (NSView *)preferencesView;
- (void)setPreferencesView:(NSView *)view;

// checkbox / radio state -> bool (state == 1)
- (void)onCheckLoginless:(NSButton *)sender;
// checkbox state stored as it is
- (void)onChangeReadAloudAlerts:(NSButton *)s;
- (void)onChangeReadAloudSlideShow:(NSButton *)s;
- (void)onChangeSoundSlideShow:(NSButton *)s;
- (void)onChangeNewDocOnFireHose:(NSButton *)s;
- (void)onChangeReadAloud:(NSButton *)s;
- (void)onChangePlayAdded:(NSButton *)s;
- (void)onChangeToolSounds:(NSButton *)s;
- (void)onChangePlayMusicOnStartup:(NSButton *)s;
- (void)onChangeMenuBarHiding:(NSButton *)s;
// popup selected index (31 reads as 30, the original's "none")
- (void)onChangeTransition:(NSPopUpButton *)s;
- (void)onChangeTransitionSound:(NSPopUpButton *)s;
- (void)onChangeBackground:(NSPopUpButton *)s;
// popup selected title
- (void)onChangeDefaultVoice:(NSPopUpButton *)s;
- (void)onChangeAutoHelpSoundDelay:(NSPopUpButton *)s;
- (void)onChangeHintsDelay:(NSPopUpButton *)s;
- (void)onChangeFontSize:(NSPopUpButton *)s;
// popup represented object (the font)
- (void)onChangeFontName:(NSPopUpButton *)s;
// text field
- (void)onChangeAutorName:(NSTextField *)s;
// credits popup: item tag 2 is "author name", which enables the name field (tag 309)
- (void)onChangeCreditsType:(NSPopUpButton *)s;
// the help checkboxes enable each other's follow-ons (hints 402 -> 404 and 405, auto help sound 405)
- (void)onChangeHints:(NSButton *)s;
- (void)onChangeAutoHelpHints:(NSButton *)s;
- (void)onChangeAutoHelpSound:(NSButton *)s;
// Slide show interval: field (305) and stepper (307) kept in step, clamped to the stepper's range.
- (void)onChangeSlideShowInterval:(id)sender;
// Update mode radios (501 / 502): picking one clears the other; the shell has no updater, so KPPreferences ignores both tags.
- (void)onChangeUpdates:(NSButton *)s;
@end
