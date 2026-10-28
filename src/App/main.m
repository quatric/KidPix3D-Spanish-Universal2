// Host shell for the Universal 2 Kid Pix 3D port. It loads the ported
// frameworks and the original resources and shows the About artwork; the
// drawing engine itself is not ported yet.
#import <Cocoa/Cocoa.h>
#import "../SMKFoundation/SMKFoundation.h"
#import "../SMKCheckForUpdates/SMKCheckForUpdates.h"

@interface KPAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, retain) NSWindow *window;
@end

@implementation KPAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification
{
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *version = [[bundle infoDictionary] objectForKey:@"CFBundleShortVersionString"];
    NSImage *logo = [[[NSImage alloc] initWithContentsOfFile:[bundle pathForResource:@"About_logo" ofType:@"tiff"]] autorelease];
    NSSize size = logo ? [logo size] : NSMakeSize(400, 200);
    NSRect frame = NSMakeRect(0, 0, MAX(size.width, 420), size.height + 60);
    self.window = [[[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable backing:NSBackingStoreBuffered defer:NO] autorelease];
    [self.window setTitle:@"Kid Pix 3D"];
    NSView *content = [self.window contentView];
    NSImageView *view = [[[NSImageView alloc] initWithFrame:NSMakeRect((frame.size.width - size.width) / 2, 60, size.width, size.height)] autorelease];
    [view setImage:logo];
    [content addSubview:view];
    NSTextField *label = [NSTextField labelWithString:[NSString stringWithFormat:@"Kid Pix 3D %@ - Universal 2 port in progress (engine not ported yet)", version ?: @"?"]];
    [label setFrame:NSMakeRect(10, 20, frame.size.width - 20, 24)];
    [label setAlignment:NSTextAlignmentCenter];
    [content addSubview:label];
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    if (getenv("KP3D_SELFTEST")) {
        NSLog(@"selftest ok: bundle id %@, FourCC %@", [EXBundleID identifier], [NSString stringWithFourCharCode:'KPXD']);
        [NSApp terminate:nil];
    }
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender
{
    return YES;
}

- (void)dealloc
{
    [_window release];
    [super dealloc];
}

@end

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        KPAppDelegate *delegate = [[KPAppDelegate alloc] init];
        [app setDelegate:delegate];
        [app run];
    }
    return 0;
}
