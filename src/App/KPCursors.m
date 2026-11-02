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

+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources { return [self cursorWithID:resourceID resourcesPath:resources color:nil]; }

+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources color:(NSColor *)color
{
    NSColor *rgbColor = [color colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
    double cr = rgbColor.redComponent, cg = rgbColor.greenComponent, cb = rgbColor.blueComponent;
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
        if (two) {      // the first picture is the tool (a white silhouette for the chalk and crayon; the marker and the pencil drawn whole, the pencil's wood,
                        // bands and eraser in their own colours), the second, on green, the part that takes the colour, laid over it
            const uint8_t *c = front + 32 * 32 * 4 + i * 4;
            if (c[1] == 0 && c[2] == 255 && c[3] == 0) {
                if (r > 40 && abs(r - g) < 16 && abs(g - b) < 16) a0 = 0;      // the bare silhouette (white, greyer on its smoothed edge): not part of the picture
            } else { r = c[1]; g = c[2]; b = c[3]; }
            if (rgbColor && a0 && b >= r * 1.2 && b > 60) {      // the art's cyan: shade from its brightness, highlights lighter (as the console's brushes and splat)
                double pr = r / 255.0, pg = g / 255.0, pb = b / 255.0;
                double k = (0.3 * pr + 0.59 * pg + 0.11 * pb) / 0.55, shade = MIN(1.0, k), white = MIN(0.4, MAX(0.0, (k - 1.0) * 0.6));
                double top = MAX(pr, MAX(pg, pb)), sat = top > 0 ? (top - MIN(pr, MIN(pg, pb))) / top : 0, t = MIN(1.0, MAX(0.0, (sat - 0.2) / 0.5)), grey = (pr + pg + pb) / 3;
                r = (uint8_t)(255 * (t * MIN(1.0, cr * shade + white) + (1 - t) * grey));
                g = (uint8_t)(255 * (t * MIN(1.0, cg * shade + white) + (1 - t) * grey));
                b = (uint8_t)(255 * (t * MIN(1.0, cb * shade + white) + (1 - t) * grey));
            }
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
        own = [@{@"Chalk": @10000, @"Crayon": @10001, @"Marker": @10002, @"Pencil": @10003, @"Eraser": @10004, @"Stamp": @10029, @"Fill": @10007,      // 10005 is the pencil end eraser of the Eraser tray, not a stamp: no tCUR is a stamp, so the stamp is placed with the crosshair
                 @"Spray": @10017, @"Airbrush": @10017, @"Text": @10019, @"ABC": @10019, @"Cut box": @10013, @"Cut oval": @10013, @"Cut free": @10013, @"Dropper": @10006, @"Grab": @10009, @"Hand": @10008, @"Help": @10023, @"Microphone": @10021} retain];
        mixers = [[NSSet setWithObjects:@"Grey", @"Solarize", @"Poster", @"Hue", @"Nuclear", @"Emboss", @"Edge", @"Mosaic", @"Smear", @"X-ray", @"Blur", @"Sepia",
                   @"Lighten", @"Darken", @"Strip", @"Pinch", @"Spherize", @"Ripple", @"Whirl", @"Shear", @"Pulse", @"Flip", @"Flip V", @"Pointilize", @"Colorize", @"Kaleido", @"Wavelet", @"Burlap", @"Bubbles", @"ColorCycle", nil] retain];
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
    return [self cursorForToolNamed:name resourcesPath:resources color:nil];
}

+ (NSCursor *)cursorForToolNamed:(NSString *)name resourcesPath:(NSString *)resources color:(NSColor *)color
{
    return [self cursorWithID:[self cursorIDForToolNamed:name] resourcesPath:resources color:color];
}
@end
