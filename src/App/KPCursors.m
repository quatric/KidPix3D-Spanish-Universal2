#import "KPPaths.h"
#import "KPCursors.h"
#import "../MHK/MHK.h"

@implementation KPCursors

static MHKArchive *Archive(NSString *resources)
{
    static MHKArchive *a;
    static NSString *from;
    if (a && [from isEqualToString:resources]) return a;
    MHKArchive *n = MHKArchiveOpen([KPResourcePath(resources, @"Data/General.MHK") fileSystemRepresentation]);
    if (!n) return a;
    if (a) MHKArchiveClose(a);
    a = n;
    [from release];
    from = [resources copy];
    return a;
}

+ (NSCursor *)cursorWithID:(int)resourceID resourcesPath:(NSString *)resources { return [self cursorWithID:resourceID resourcesPath:resources color:nil]; }

// Art drawn in one hue (the colour part's cyan, the marker's green) in the chosen colour: shaded from its brightness, highlights lighter, as the
// console's brushes and splat. `bright` is the art's brightness that maps to the colour itself.
static void Recolor(double *pr, double *pg, double *pb, double cr, double cg, double cb, double bright)
{
    double k = (0.3 * *pr + 0.59 * *pg + 0.11 * *pb) / bright, shade = MIN(1.0, k), white = MIN(0.4, MAX(0.0, (k - 1.0) * 0.6));
    double top = MAX(*pr, MAX(*pg, *pb)), sat = top > 0 ? (top - MIN(*pr, MIN(*pg, *pb))) / top : 0, t = MIN(1.0, MAX(0.0, (sat - 0.2) / 0.5)), grey = (*pr + *pg + *pb) / 3;
    *pr = t * MIN(1.0, cr * shade + white) + (1 - t) * grey;
    *pg = t * MIN(1.0, cg * shade + white) + (1 - t) * grey;
    *pb = t * MIN(1.0, cb * shade + white) + (1 - t) * grey;
}

// Whether pixel i of a two picture cursor's first picture is the bare white silhouette rather than the tool. The picture is premultiplied, so
// its smoothed edge is white at a low alpha (11, 11, 11 at 11); a light, nearly grey pixel next to that edge is the silhouette's too (the
// pencil's outline is tinted a little), while one inside the tool (a highlight on the pencil's ferrule) is the tool's.
static BOOL Bare(const uint8_t *front, int i)
{
    const uint8_t *p = front + i * 4;
    if (!p[0]) return NO;
    if (p[1] > 40 && abs(p[1] - p[2]) < 16 && abs(p[2] - p[3]) < 16) return YES;
    double k = 255.0 / p[0], r = p[1] * k, g = p[2] * k, b = p[3] * k, lo = MIN(r, MIN(g, b)), hi = MAX(r, MAX(g, b));
    if (lo < 150 || hi - lo > 48) return NO;
    if (p[0] < 255) return YES;
    int x = i % 32, y = i / 32;
    for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
        int nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx > 31 || ny > 31 || front[(ny * 32 + nx) * 4] < 255) return YES;
    }
    return NO;
}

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
    // each picture follows its own 8 byte record (32, 32, 128 bytes a row, 0x2005): the one picture's at +20, the two pictures' at +24 and +4128
    const uint8_t *front = d + (two ? 32 : 28);
    uint8_t px[32 * 32 * 4];
    for (int i = 0; i < 32 * 32; i++) {
        uint8_t a0 = front[i * 4], r = front[i * 4 + 1], g = front[i * 4 + 2], b = front[i * 4 + 3];
        if (two) {      // the first picture is the tool (a white silhouette for the chalk and crayon; the marker and the pencil drawn whole, the pencil's wood,
                        // bands and eraser in their own colours), the second, on green, the part that takes the colour, laid over it
            const uint8_t *c = front + 32 * 32 * 4 + 8 + i * 4;
            BOOL bare = Bare(front, i);      // the bare silhouette (white, greyer on its smoothed edge): not part of the picture
            double under = bare ? 0 : a0 / 255.0;      // how much of the tool shows where the colour part does not
            // The colour part's edge is its cyan blended into the green key: the blue says how much of the art a pixel holds (the key has none, the
            // art about 220), so the art is unmixed from the green and laid over the tool by that much, instead of keeping the green as colour.
            double cover = 0, pr = 0, pg = 0, pb = 0;
            if (!(c[1] == 0 && c[2] == 255 && c[3] == 0)) {
                cover = c[2] > c[3] + 10 ? MIN(1.0, c[3] / 220.0) : 1;
                if (cover > 0) {
                    pr = MIN(1.0, c[1] / 255.0 / cover);
                    pg = MIN(1.0, MAX(0.0, (c[2] / 255.0 - (1 - cover)) / cover));
                    pb = MIN(1.0, c[3] / 255.0 / cover);
                }
                cover *= a0 / 255.0;      // inside the silhouette's smoothed outline
            }
            if (rgbColor && cover > 0 && pb >= pr * 1.2 && pb > 60 / 255.0) Recolor(&pr, &pg, &pb, cr, cg, cb, 0.55);      // the art's cyan
            if (rgbColor && under > 0 && g > r * 1.3 && g > b * 1.3 && g > 60) {      // the tool drawn in the default green (the marker): its ink in the colour too, so no green rim shows
                double tr = r / 255.0, tg = g / 255.0, tb = b / 255.0;
                Recolor(&tr, &tg, &tb, cr, cg, cb, 0.5);
                r = (uint8_t)lround(255 * tr); g = (uint8_t)lround(255 * tg); b = (uint8_t)lround(255 * tb);
            }
            double alpha = cover + (1 - cover) * under, rest = (1 - cover) * under;      // the colour part over the tool, premultiplied
            px[i * 4] = (uint8_t)lround(255 * cover * pr + rest * r);
            px[i * 4 + 1] = (uint8_t)lround(255 * cover * pg + rest * g);
            px[i * 4 + 2] = (uint8_t)lround(255 * cover * pb + rest * b);
            px[i * 4 + 3] = (uint8_t)lround(255 * alpha);
            continue;
        }
        px[i * 4] = (uint8_t)(r * a0 / 255); px[i * 4 + 1] = (uint8_t)(g * a0 / 255); px[i * 4 + 2] = (uint8_t)(b * a0 / 255); px[i * 4 + 3] = a0;
    }
    if (two && px[(hy * 32 + hx) * 4 + 3] <= 128) {
        // the hot spot lies on the white silhouette's edge, which is not drawn: it moves to the nearest pixel of the tool, so the point drawn
        // is the tip seen (the pencil's (2, 30) is two pixels under its lead, at (3, 28))
        int best = INT_MAX, bx = hx, by = hy;
        for (int y = 0; y < 32; y++) for (int x = 0; x < 32; x++) {
            int dd = (x - hx) * (x - hx) + (y - hy) * (y - hy);
            if (px[(y * 32 + x) * 4 + 3] > 128 && dd < best) { best = dd; bx = x; by = y; }
        }
        if (best <= 16) { hx = bx; hy = by; }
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
                 @"Spray": @10017, @"Airbrush": @10017, @"Text": @10019, @"ABC": @10019, @"Cut box": @10013, @"Cut oval": @10013, @"Cut free": @10013, @"Dropper": @10006, @"Grab": @10009, @"Hand": @10008, @"Help": @10023, @"Microphone": @10021,
                 @"Wand": @10011} retain];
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
