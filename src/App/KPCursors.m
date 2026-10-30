#import "KPCursors.h"
#import "../MHK/MHK.h"

@implementation KPCursors

static MHKArchive *Archive(NSString *resources)
{
    static MHKArchive *a;
    static NSString *from;
    if (a && [from isEqualToString:resources]) return a;
    MHKArchive *n = MHKArchiveOpen([[resources stringByAppendingPathComponent:@"Data/General.MHK"] fileSystemRepresentation]);
    if (!n) return a;
    if (a) MHKArchiveClose(a);
    a = n;
    [from release];
    from = [resources copy];
    return a;
}

+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources
{
    MHKArchive *a = Archive(resources);
    size_t len = 0;
    const uint8_t *d = a ? MHKArchiveResourceData(a, MHK_TYPE('t', 'C', 'U', 'R'), (uint16_t)resourceID, &len) : NULL;
    if (!d || len < 28 || d[0] != 'I' || d[1] != 'C') return nil;
    BOOL two = len == 8232;
    if (!two && len != 4124) return nil;
    int hx = (d[2] << 8) | d[3], hy = (d[4] << 8) | d[5];
    const uint8_t *front = d + (two ? 40 : 28);
    uint8_t px[32 * 32 * 4];
    for (int i = 0; i < 32 * 32; i++) {
        uint8_t a0 = front[i * 4], r = front[i * 4 + 1], g = front[i * 4 + 2], b = front[i * 4 + 3];
        if (two) {      // the colours are in the second picture, on green, and the silhouette decides where the cursor is
            const uint8_t *c = front + 32 * 32 * 4 + i * 4;
            r = c[1]; g = c[2]; b = c[3];
            if (r == 0 && g == 255 && b == 0) a0 = 0;
        }
        px[i * 4] = (uint8_t)(r * a0 / 255); px[i * 4 + 1] = (uint8_t)(g * a0 / 255); px[i * 4 + 2] = (uint8_t)(b * a0 / 255); px[i * 4 + 3] = a0;
    }
    NSBitmapImageRep *rep = [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:32 pixelsHigh:32 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                                                                   colorSpaceName:NSDeviceRGBColorSpace bitmapFormat:0 bytesPerRow:128 bitsPerPixel:32] autorelease];
    memcpy([rep bitmapData], px, sizeof px);
    NSImage *img = [[[NSImage alloc] initWithSize:NSMakeSize(32, 32)] autorelease];
    [img addRepresentation:rep];
    return [[[NSCursor alloc] initWithImage:img hotSpot:NSMakePoint(hx, hy)] autorelease];
}

+ (int)cursorIDForToolNamed:(NSString *)name
{
    static NSDictionary *own;
    static NSSet *mixers, *shapes;
    if (!own) {
        own = [@{@"Chalk": @10000, @"Crayon": @10001, @"Marker": @10002, @"Pencil": @10003, @"Eraser": @10004, @"Stamp": @10005, @"Fill": @10007,
                 @"Spray": @10017, @"Airbrush": @10017, @"Text": @10019, @"ABC": @10019, @"Cut box": @10013, @"Cut oval": @10013, @"Cut free": @10013, @"Dropper": @10006, @"Grab": @10009, @"Hand": @10008, @"Help": @10023, @"Microphone": @10021} retain];
        mixers = [[NSSet setWithObjects:@"Grey", @"Solarize", @"Poster", @"Hue", @"Nuclear", @"Emboss", @"Edge", @"Mosaic", @"Smear", @"X-ray", @"Blur", @"Sepia",
                   @"Lighten", @"Darken", @"Strip", @"Pinch", @"Spherize", @"Ripple", @"Whirl", @"Shear", @"Pulse", @"Flip", @"Flip V", @"Pointilize", @"Colorize", nil] retain];
        shapes = [[NSSet setWithObjects:@"Line", @"Curve", @"Square", @"Circle", @"Oval", @"Box", @"Poly", @"Poly line", @"Poly fill", @"Dot2Dot", nil] retain];
    }
    NSNumber *n = own[name];
    if (n) return n.intValue;
    if ([mixers containsObject:name]) return 10010;
    if ([shapes containsObject:name]) return 10029;
    return 10015;       // the paintbrush for every brush
}

+ (NSCursor *)cursorForToolNamed:(NSString *)name resourcesPath:(NSString *)resources
{
    return [self cursorWithID:[self cursorIDForToolNamed:name] resourcesPath:resources];
}
@end
