// Host shell for the Universal 2 Kid Pix 3D port. It loads the ported
// frameworks and the original resources and shows the About artwork; the
// drawing engine itself is not ported yet.
#import <Cocoa/Cocoa.h>
#import "../SMKFoundation/SMKFoundation.h"
#import "../SMKCheckForUpdates/SMKCheckForUpdates.h"
#import "../MHK/MHK.h"
#import "../MHK/MHKImage.h"
#import "../MHK/MHKPlayer.h"

@interface KPAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, retain) NSWindow *window;
@end

// The first large bitmap of the first background library under KP3D_LIBRARIES
// (the folder holding Backgrounds, Frames and so on), or nil.
// Scene sceneID of a 3D scene library: its picture with the foreground layers
// of its script drawn over it.
static NSImage *KPComposedScene(MHKArchive *archive, uint16_t sceneID)
{
    size_t length;
    const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'B', 'M', 'P'), sceneID, &length);
    CGImageRef picture = data ? MHKImageCreate(data, length, NULL) : NULL;
    MHKPlayer *player = MHKPlayerCreate(archive, sceneID);
    if (!picture)
        return nil;
    size_t width = CGImageGetWidth(picture), height = CGImageGetHeight(picture);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, 0, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), picture);
    if (player) {
        // The player's canvas is taller than the picture; its top left is the picture's top left.
        CGContextTranslateCTM(context, 0, (CGFloat)height - MHKPlayerSize(player).height);
        MHKPlayerDrawFrame(player, 0, context);
        MHKPlayerFree(player);
    }
    CGImageRef composed = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    CGImageRelease(picture);
    NSImage *result = [[[NSImage alloc] initWithCGImage:composed size:NSZeroSize] autorelease];
    CGImageRelease(composed);
    return result;
}

static NSImage *KPFirstLibraryImage(void)
{
    const char *root = getenv("KP3D_LIBRARIES");
    if (!root)
        return nil;
    NSString *scenes = [[[NSString stringWithUTF8String:root] stringByAppendingPathComponent:@"Backgrounds"] stringByAppendingPathComponent:@"3D Scene.klb"];
    MHKArchive *sceneArchive = MHKArchiveOpen([scenes fileSystemRepresentation]);
    if (sceneArchive) {
        NSImage *scene = KPComposedScene(sceneArchive, 4);
        MHKArchiveClose(sceneArchive);
        if (scene)
            return scene;
    }
    NSString *folder = [[NSString stringWithUTF8String:root] stringByAppendingPathComponent:@"Backgrounds"];
    NSArray *names = [[[NSFileManager defaultManager] contentsOfDirectoryAtPath:folder error:NULL] sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *name in names) {
        if (![[name pathExtension] isEqualToString:@"klb"])
            continue;
        MHKArchive *archive = MHKArchiveOpen([[folder stringByAppendingPathComponent:name] fileSystemRepresentation]);
        if (!archive)
            continue;
        uint16_t ids[4096];
        uint32_t tag = MHK_TYPE('t', 'B', 'M', 'P');
        uint32_t count = MHKArchiveResourceIDs(archive, tag, ids, 4096);
        NSImage *result = nil;
        for (uint32_t i = 0; i < count && i < 4096 && !result; i++) {
            size_t length;
            const uint8_t *data = MHKArchiveResourceData(archive, tag, ids[i], &length);
            CGImageRef image = data ? MHKImageCreate(data, length, NULL) : NULL;
            if (image && CGImageGetWidth(image) >= 300)
                result = [[[NSImage alloc] initWithCGImage:image size:NSZeroSize] autorelease];
            CGImageRelease(image);
        }
        MHKArchiveClose(archive);
        if (result)
            return result;
    }
    return nil;
}

@implementation KPAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification
{
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *version = [[bundle infoDictionary] objectForKey:@"CFBundleShortVersionString"];
    NSImage *logo = KPFirstLibraryImage();
    if (!logo)
        logo = [[[NSImage alloc] initWithContentsOfFile:[bundle pathForResource:@"About_logo" ofType:@"tiff"]] autorelease];
    NSSize size = logo ? [logo size] : NSMakeSize(400, 200);
    NSRect frame = NSMakeRect(0, 0, MAX(size.width, 420), size.height + 60);
    self.window = [[[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable backing:NSBackingStoreBuffered defer:NO] autorelease];
    [self.window setTitle:@"Kid Pix 3D"];
    NSView *content = [self.window contentView];
    NSImageView *view = [[[NSImageView alloc] initWithFrame:NSMakeRect((frame.size.width - size.width) / 2, 60, size.width, size.height)] autorelease];
    [view setImage:logo];
    [content addSubview:view];
    NSTextField *label = [NSTextField labelWithString:[NSString stringWithFormat:@"Kid Pix 3D %@ - Universal 2 port in progress, engine not ported yet", version ?: @"?"]];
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
