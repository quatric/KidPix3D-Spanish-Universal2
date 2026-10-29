#import "KPPrefPanel.h"
#import "KPPreferences.h"

@implementation KPPrefPanel {
    NSView *_view;
}

- (instancetype)initWithPreferencesView:(NSView *)view
{
    if ((self = [super init])) _view = [view retain];
    return self;
}

- (NSView *)preferencesView { return _view; }
- (void)setPreferencesView:(NSView *)v { if (v != _view) { [_view release]; _view = [v retain]; } }
- (NSArray *)toolbarItemIdentifiers { return [KPPreferences pageNames]; }

static void Store(id value, NSControl *s) { [KPPreferences setValue:value forTag:(int)s.tag]; }
- (void)storeState:(NSButton *)s { Store(@(s.state), s); }
- (void)storeIndex:(NSPopUpButton *)s { NSInteger i = s.indexOfSelectedItem; Store(@(i == 31 ? 30 : i), s); }
- (void)storeTitle:(NSPopUpButton *)s { Store(s.selectedItem.title, s); }

- (void)onCheckLoginless:(NSButton *)s { Store(@(s.state == NSControlStateValueOn), s); }
- (void)onChangeReadAloudAlerts:(NSButton *)s { [self storeState:s]; }
- (void)onChangeReadAloudSlideShow:(NSButton *)s { [self storeState:s]; }
- (void)onChangeSoundSlideShow:(NSButton *)s { [self storeState:s]; }
- (void)onChangeNewDocOnFireHose:(NSButton *)s { [self storeState:s]; }
- (void)onChangeReadAloud:(NSButton *)s { [self storeState:s]; }
- (void)onChangePlayAdded:(NSButton *)s { [self storeState:s]; }
- (void)onChangeToolSounds:(NSButton *)s { [self storeState:s]; }
- (void)onChangePlayMusicOnStartup:(NSButton *)s { [self storeState:s]; }
- (void)onChangeMenuBarHiding:(NSButton *)s { [self storeState:s]; }

- (void)onChangeTransition:(NSPopUpButton *)s { [self storeIndex:s]; }
- (void)onChangeTransitionSound:(NSPopUpButton *)s { [self storeIndex:s]; }
- (void)onChangeBackground:(NSPopUpButton *)s { Store(@(s.indexOfSelectedItem), s); }

- (void)onChangeDefaultVoice:(NSPopUpButton *)s { [self storeTitle:s]; }
- (void)onChangeAutoHelpSoundDelay:(NSPopUpButton *)s { [self storeTitle:s]; }
- (void)onChangeHintsDelay:(NSPopUpButton *)s { [self storeTitle:s]; }
- (void)onChangeFontSize:(NSPopUpButton *)s { [self storeTitle:s]; }
- (void)onChangeFontName:(NSPopUpButton *)s { id f = s.selectedItem.representedObject; if (f) Store(f, s); }

- (void)onChangeAutorName:(NSTextField *)s { Store(s.stringValue, s); }

- (void)onChangeCreditsType:(NSPopUpButton *)s
{
    NSInteger t = s.selectedItem.tag;
    [(NSControl *)[_view viewWithTag:309] setEnabled:t == 2];
    Store(@(t), s);
}

- (void)onChangeHints:(NSButton *)s
{
    Store(@(s.state), s);
    [(NSControl *)[_view viewWithTag:402] setEnabled:s.state == NSControlStateValueOn];
}

- (void)onChangeAutoHelpHints:(NSButton *)s
{
    Store(@(s.state), s);
    BOOL on = s.state == NSControlStateValueOn;
    NSButton *sound = (NSButton *)[_view viewWithTag:404];
    [sound setEnabled:on];
    [(NSControl *)[_view viewWithTag:405] setEnabled:on && sound.state == NSControlStateValueOn];
}

- (void)onChangeAutoHelpSound:(NSButton *)s
{
    Store(@(s.state), s);
    [(NSControl *)[_view viewWithTag:405] setEnabled:s.state == NSControlStateValueOn];
}

- (void)onChangeSlideShowInterval:(id)sender
{
    NSControl *field = [_view viewWithTag:305];
    NSStepper *stepper = (NSStepper *)[_view viewWithTag:307];
    if (!field || !stepper) return;
    double v = sender == stepper ? stepper.doubleValue : field.doubleValue;
    if (sender != stepper && v == 0) v = stepper.minValue;
    v = MAX(stepper.minValue, MIN(stepper.maxValue, v));
    stepper.doubleValue = v;
    field.doubleValue = v;
    [KPPreferences setValue:@(v) forTag:305];
}

- (void)onChangeUpdates:(NSButton *)s
{
    int other = (int)(s.tag == 501 ? 502 : 501);
    [KPPreferences setValue:@0 forTag:other];
    Store(@(s.state), s);
}

- (void)dealloc { [_view release]; [super dealloc]; }
@end
