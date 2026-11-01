#import "KPEaselView.h"
#import "../MHK/MHK.h"
#import "../MHK/MHKImage.h"
#import "../MHK/MHKPlayer.h"
#import "KPSoundPlayer.h"

typedef struct {
    int message;
    NSRect rect;
    CGImageRef normal, pressed;
    int pressSound;       // tWAV id, 0 none
    BOOL toggle;
    BOOL tray;
} EaselButton;

@implementation KPEaselView {
    MHKArchive *_archive;
    CGImageRef _background;
    EaselButton *_buttons;
    NSUInteger _count;
    NSInteger _down;      // index of the held button, -1 none
    KPSoundPlayer *_player;
    NSString *_lastSound;
    BOOL _sound;
    NSString *_resources;
    MHKArchive *_tp;
    CGImageRef _trayBackdrop;
    NSRect _trayBackdropRect;
    int _trayTable;
    NSSize _dialogSize;      // non-zero for a dialog: the size of its picture
}
@synthesize pictureHandler, messageHandler, trayHandler, drawingRect = _drawingRect;
@synthesize trayTable = _trayTable;

static CGImageRef FrameImage(MHKArchive *a, uint16_t script, NSRect *rect, int *soundArg)
{
    MHKPlayer *p = MHKPlayerCreate(a, script);
    if (!p) return NULL;
    CGSize s = MHKPlayerSize(p);
    size_t n = 0;
    const uint8_t *data = MHKArchiveResourceData(a, MHK_TYPE('t', 'S', 'C', 'R'), script, &n);
    MHKScript *m = data ? MHKScriptCreate(data, n) : NULL;
    if (m) {
        if (rect) *rect = NSMakeRect(m->left, m->top, s.width, s.height);
        if (soundArg) for (uint32_t i = 0; i < m->commandCount; i++)
            if (m->commands[i].op == 3 && m->commands[i].itemCount) *soundArg = m->args[m->commands[i].firstItem];
        MHKScriptFree(m);
    }
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(NULL, (size_t)s.width, (size_t)s.height, 8, 0, cs, kCGImageAlphaPremultipliedLast);
    MHKPlayerDrawFrame(p, 0, c);
    CGImageRef img = CGBitmapContextCreateImage(c);
    CGContextRelease(c); CGColorSpaceRelease(cs); MHKPlayerFree(p);
    return img;
}

+ (instancetype)easelViewWithResourcesPath:(NSString *)resources
{
    return [self consoleViewWithResourcesPath:resources file:@"en.lproj/Data/Easel.MHK" background:1000 table:75];
}

+ (instancetype)slideShowViewWithResourcesPath:(NSString *)resources
{
    return [self consoleViewWithResourcesPath:resources file:@"en.lproj/Data/Picker.MHK" background:5000 table:888];
}

+ (instancetype)dialogViewWithResourcesPath:(NSString *)resources name:(NSString *)name
{
    NSString *file = [NSString stringWithFormat:@"en.lproj/Data/%@.MHK", name];
    MHKArchive *a = MHKArchiveOpen([[resources stringByAppendingPathComponent:file] fileSystemRepresentation]);
    if (!a) return nil;
    uint16_t scr[256], btn[16];
    uint32_t ns = MHKArchiveResourceIDs(a, MHK_TYPE('t', 'S', 'C', 'R'), scr, 256), nb = MHKArchiveResourceIDs(a, MHK_TYPE('M', 'B', 'T', 'N'), btn, 16);
    uint16_t first = 0xffff;
    for (uint32_t i = 0; i < ns && i < 256; i++) if (scr[i] < first) first = scr[i];
    MHKArchiveClose(a);
    if (first == 0xffff) return nil;
    KPEaselView *v = [self consoleViewWithResourcesPath:resources file:file background:first table:nb ? btn[0] : 0];
    if (!v) return nil;
    // The picture is every script of the archive that no button uses (the panel, the labels, the fields' backdrops) drawn where its rectangle puts it;
    // the panel reaches past the first script's own rectangle.
    NSMutableSet *used = [NSMutableSet set];
    size_t blen = 0;
    const uint8_t *table = nb ? MHKArchiveResourceData(v->_archive, MHK_TYPE('M', 'B', 'T', 'N'), btn[0], &blen) : NULL;
    for (size_t o = 0; table && o + 32 <= blen; o += 32) {
        for (int k = 0; k < 16; k++) { int id = (table[o + 2 * k] << 8) | table[o + 2 * k + 1]; if ((k < 4 || k == 10) && id) [used addObject:@(id)]; }
    }
    NSMutableArray *players = [NSMutableArray array];
    NSRect all = NSZeroRect;
    BOOL have = NO;
    for (uint32_t i = 0; i < ns && i < 256; i++) {
        if ([used containsObject:@(scr[i])]) continue;
        NSRect sr;
        CGImageRef probe = FrameImage(v->_archive, scr[i], &sr, NULL);
        if (!probe) continue;
        CGImageRelease(probe);
        MHKPlayer *pl = MHKPlayerCreate(v->_archive, scr[i]);
        if (!pl) continue;
        CGRect cb = MHKPlayerContentBounds(pl, 0);
        if (CGRectIsNull(cb)) { MHKPlayerFree(pl); continue; }
        NSRect stage = NSMakeRect(sr.origin.x + cb.origin.x, sr.origin.y + cb.origin.y, cb.size.width, cb.size.height);
        if (have && !NSIntersectsRect(NSInsetRect(all, -20, -20), stage)) { MHKPlayerFree(pl); continue; }     // scripts off the panel keep another frame of reference
        all = have ? NSUnionRect(all, stage) : stage;
        have = YES;
        [players addObject:@[[NSValue valueWithPointer:pl], @(sr.origin.x), @(sr.origin.y), @(scr[i])]];
    }
    if (!have) return nil;
    NSRect r = all;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef bc = CGBitmapContextCreate(NULL, (size_t)r.size.width, (size_t)r.size.height, 8, 0, cs, kCGImageAlphaPremultipliedLast);
    for (NSArray *e in players) {
        MHKPlayer *pl = [[e objectAtIndex:0] pointerValue];
        MHKPlayerDrawFrameAt(pl, 0, bc, [e[1] doubleValue] - r.origin.x, [e[2] doubleValue] - r.origin.y, r.size.height);
        MHKPlayerFree(pl);
    }
    CGImageRef pic = CGBitmapContextCreateImage(bc);
    CGContextRelease(bc); CGColorSpaceRelease(cs);
    CGImageRelease(v->_background);
    v->_background = pic;
    for (NSUInteger i = 0; i < v->_count; i++) { v->_buttons[i].rect.origin.x -= r.origin.x; v->_buttons[i].rect.origin.y -= r.origin.y; }
    v->_drawingRect = NSZeroRect;
    [v setFrameSize:r.size];
    v->_dialogSize = r.size;
    return v;
}

+ (instancetype)consoleViewWithResourcesPath:(NSString *)resources file:(NSString *)file background:(int)backgroundID table:(int)tableID
{
    NSString *path = [resources stringByAppendingPathComponent:file];
    MHKArchive *a = MHKArchiveOpen([path fileSystemRepresentation]);
    if (!a) return nil;
    KPEaselView *v = [[[self alloc] initWithFrame:NSMakeRect(0, 0, 1024, 768)] autorelease];
    v->_archive = a;
    v->_down = -1;
    v->_resources = [resources copy];
    v->_sound = YES;
    size_t n = 0;
    uint16_t pid[4];
    size_t pl = 0;
    const uint8_t *pd = MHKArchiveResourceIDs(a, MHK_TYPE('t', 'P', 'A', 'L'), pid, 4) ? MHKArchiveResourceData(a, MHK_TYPE('t', 'P', 'A', 'L'), pid[0], &pl) : NULL;
    uint8_t pal[768];
    if (pd) MHKPaletteExpand(pd, pl, pal);
    const uint8_t *bg = MHKArchiveResourceData(a, MHK_TYPE('t', 'B', 'M', 'P'), (uint16_t)backgroundID, &n);
    if (bg) v->_background = MHKImageCreate(bg, n, pd ? pal : NULL);
    // the white drawing area: the largest white run found along the middle row and column of the picture
    v->_drawingRect = NSMakeRect(164, 67, 720, 542);
    if (v->_background) {
        size_t w = CGImageGetWidth(v->_background), h = CGImageGetHeight(v->_background);
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        uint8_t *px = calloc(w * h, 4);
        CGContextRef c = CGBitmapContextCreate(px, w, h, 8, w * 4, cs, kCGImageAlphaPremultipliedLast);
        CGContextDrawImage(c, CGRectMake(0, 0, w, h), v->_background);
        #define WHITE(x, y) (px[((y) * w + (x)) * 4] == 255 && px[((y) * w + (x)) * 4 + 1] == 255 && px[((y) * w + (x)) * 4 + 2] == 255)
        size_t cx = w / 2, cy = h / 2;           // the image rows run top to bottom in this buffer
        size_t x0 = cx, x1 = cx, y0 = cy, y1 = cy;
        while (x0 > 0 && WHITE(x0 - 1, cy)) x0--;
        while (x1 + 1 < w && WHITE(x1 + 1, cy)) x1++;
        while (y0 > 0 && WHITE(cx, y0 - 1)) y0--;
        while (y1 + 1 < h && WHITE(cx, y1 + 1)) y1++;
        if (x1 > x0 + 300 && y1 > y0 + 300) v->_drawingRect = NSMakeRect(x0, y0, x1 - x0 + 1, y1 - y0 + 1);
        CGContextRelease(c); CGColorSpaceRelease(cs); free(px);
    }
    size_t len = 0;
    const uint8_t *table = MHKArchiveResourceData(a, MHK_TYPE('M', 'B', 'T', 'N'), (uint16_t)tableID, &len);
    v->_buttons = calloc(len / 32 + 1, sizeof(EaselButton));
    for (size_t r = 0; table && r + 32 <= len; r += 32) {
        uint16_t s[16];
        for (int k = 0; k < 16; k++) s[k] = (uint16_t)((table[r + 2 * k] << 8) | table[r + 2 * k + 1]);
        if (!s[0]) continue;
        EaselButton b = {0};
        int arg0 = -1, arg1 = -1;
        b.message = s[6];
        b.toggle = s[4] == 2;
        b.normal = FrameImage(a, s[0], &b.rect, &arg0);
        if (s[1]) b.pressed = FrameImage(a, s[1], NULL, &arg1);
        if (arg1 >= 0) b.pressSound = MHKArchiveResourceData(a, MHK_TYPE('t', 'W', 'A', 'V'), (uint16_t)(backgroundID + arg1), &n) ? backgroundID + arg1 : 0;   // the sounds are numbered from the picture's id
        if (!b.normal) continue;
        v->_buttons[v->_count++] = b;
    }
    return v;
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }     // the press that activates the window must still press the button
- (BOOL)hasButtonAtPoint:(NSPoint)p { return [self buttonAtPoint:p] >= 0; }

- (NSUInteger)showTrayTable:(int)mbtn backdrop:(int)script
{
    // drop the old tray
    NSUInteger keep = 0;
    for (NSUInteger i = 0; i < _count; i++) {
        if (_buttons[i].tray) { CGImageRelease(_buttons[i].normal); CGImageRelease(_buttons[i].pressed); }
        else _buttons[keep++] = _buttons[i];
    }
    _count = keep;
    CGImageRelease(_trayBackdrop);
    _trayBackdrop = NULL;
    _trayTable = 0;
    _down = -1;
    if (!mbtn) { [self setNeedsDisplay:YES]; return 0; }
    if (!_tp) _tp = MHKArchiveOpen([[_resources stringByAppendingPathComponent:@"en.lproj/Data/Tools/Tp.MHK"] fileSystemRepresentation]);
    if (!_tp) return 0;
    size_t len = 0;
    const uint8_t *table = MHKArchiveResourceData(_tp, MHK_TYPE('M', 'B', 'T', 'N'), (uint16_t)mbtn, &len);
    if (!table) return 0;
    if (script) _trayBackdrop = FrameImage(_tp, (uint16_t)script, &_trayBackdropRect, NULL);
    _buttons = realloc(_buttons, (_count + len / 32 + 1) * sizeof(EaselButton));
    NSUInteger made = 0;
    for (size_t r = 0; r + 32 <= len; r += 32) {
        uint16_t s[16];
        for (int k = 0; k < 16; k++) s[k] = (uint16_t)((table[r + 2 * k] << 8) | table[r + 2 * k + 1]);
        if (!s[0]) continue;
        EaselButton b = {0};
        int arg1 = -1, arg0 = -1;
        b.message = s[6];
        b.toggle = s[4] == 2;
        b.tray = YES;
        b.normal = FrameImage(_tp, s[0], &b.rect, &arg0);
        if (s[1]) b.pressed = FrameImage(_tp, s[1], NULL, &arg1);
        if (!b.normal) continue;
        _buttons[_count++] = b;
        made++;
    }
    _trayTable = mbtn;
    [self setNeedsDisplay:YES];
    return made;
}

- (NSArray *)trayMessages
{
    NSMutableArray *m = [NSMutableArray array];
    for (NSUInteger i = 0; i < _count; i++) if (_buttons[i].tray) [m addObject:@(_buttons[i].message)];
    return m;
}

- (void)pressTrayMessage:(int)message
{
    for (NSUInteger i = 0; i < _count; i++) if (_buttons[i].tray && _buttons[i].message == message) { if (trayHandler) trayHandler(message); return; }
}
- (NSUInteger)buttonCount { return _count; }
- (NSString *)lastSoundName { return _lastSound; }
- (void)setSoundEnabled:(BOOL)e { _sound = e; }

- (NSArray *)buttonMessages
{
    NSMutableArray *m = [NSMutableArray array];
    for (NSUInteger i = 0; i < _count; i++) [m addObject:@(_buttons[i].message)];
    return m;
}

- (NSRect)rectForMessage:(int)message
{
    for (NSUInteger i = 0; i < _count; i++) if (_buttons[i].message == message) return _buttons[i].rect;
    return NSZeroRect;
}

static void DrawImage(CGImageRef img, NSRect r)
{
    if (!img) return;
    CGContextRef c = [[NSGraphicsContext currentContext] CGContext];
    CGContextSaveGState(c);
    CGContextTranslateCTM(c, r.origin.x, r.origin.y + r.size.height);      // the view is flipped: draw the image right way up
    CGContextScaleCTM(c, 1, -1);
    CGContextDrawImage(c, CGRectMake(0, 0, r.size.width, r.size.height), img);
    CGContextRestoreGState(c);
}

- (void)drawRect:(NSRect)dirty
{
    DrawImage(_background, _dialogSize.width ? NSMakeRect(0, 0, _dialogSize.width, _dialogSize.height) : NSMakeRect(0, 0, 1024, 768));
    DrawImage(_trayBackdrop, _trayBackdropRect);
    for (NSUInteger i = 0; i < _count; i++)
        DrawImage((NSInteger)i == _down && _buttons[i].pressed ? _buttons[i].pressed : _buttons[i].normal, _buttons[i].rect);
}

- (NSInteger)buttonAtPoint:(NSPoint)p
{
    for (NSInteger i = (NSInteger)_count - 1; i >= 0; i--) {
        NSRect r = _buttons[i].rect;
        if (!NSPointInRect(p, r)) continue;
        // only where the art is not transparent
        CGImageRef img = _buttons[i].normal;
        size_t x = (size_t)(p.x - r.origin.x), y = (size_t)(p.y - r.origin.y);
        uint8_t px[4] = {0, 0, 0, 0};
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        CGContextRef c = CGBitmapContextCreate(px, 1, 1, 8, 4, cs, kCGImageAlphaPremultipliedLast);
        CGContextDrawImage(c, CGRectMake(-(CGFloat)x, -(CGFloat)(CGImageGetHeight(img) - 1 - y), CGImageGetWidth(img), CGImageGetHeight(img)), img);
        CGContextRelease(c); CGColorSpaceRelease(cs);
        if (px[3] > 16) return i;
    }
    return -1;
}

- (void)playSoundForButton:(NSUInteger)i
{
    if (!_sound || !_buttons[i].pressSound || getenv("KP3D_NOSOUND")) return;
    if (!_player) _player = [[KPSoundPlayer alloc] init];
    [_lastSound release];
    _lastSound = [[NSString stringWithFormat:@"%d", _buttons[i].pressSound] retain];
    [_player playSound:(uint16_t)_buttons[i].pressSound fromArchive:_archive];
}

- (void)mouseDown:(NSEvent *)e
{
    _down = [self buttonAtPoint:[self convertPoint:e.locationInWindow fromView:nil]];
    if (_down >= 0) { [self playSoundForButton:(NSUInteger)_down]; [self setNeedsDisplayInRect:_buttons[_down].rect]; }
    else if (pictureHandler) pictureHandler([self convertPoint:e.locationInWindow fromView:nil]);
}

- (void)mouseUp:(NSEvent *)e
{
    NSInteger was = _down;
    _down = -1;
    if (was < 0) return;
    [self setNeedsDisplayInRect:_buttons[was].rect];
    if ([self buttonAtPoint:[self convertPoint:e.locationInWindow fromView:nil]] == was ) {
        if (_buttons[was].tray) { if (trayHandler) trayHandler(_buttons[was].message); }
        else if (messageHandler) messageHandler(_buttons[was].message);
    }
}

- (void)pressMessage:(int)message
{
    for (NSUInteger i = 0; i < _count; i++) if (_buttons[i].message == message) {
        [self playSoundForButton:i];
        if (messageHandler) messageHandler(message);
        return;
    }
}

- (void)dealloc
{
    for (NSUInteger i = 0; i < _count; i++) { CGImageRelease(_buttons[i].normal); CGImageRelease(_buttons[i].pressed); }
    free(_buttons);
    CGImageRelease(_background);
    CGImageRelease(_trayBackdrop);
    if (_tp) MHKArchiveClose(_tp);
    [_resources release];
    if (_archive) MHKArchiveClose(_archive);
    [_player release]; [_lastSound release]; [pictureHandler release]; [messageHandler release];
    [super dealloc];
}
@end
