#import <Foundation/Foundation.h>
#include <zlib.h>
#include "MHKSWF.h"

typedef struct { double x, y; } Pt;
typedef struct { Pt a, c, b; BOOL curve; int fill0, fill1, line; } Edge; // c is the control point of a curve

typedef struct {
    int type; // 0 solid, 1 linear, 2 radial, 3 bitmap
    float color[4];
    CGAffineTransform matrix;
    int stops; float stopRatio[16]; float stopColor[16][4];
    int bitmap;
} FillStyle;
typedef struct { double width; float color[4]; } LineStyle;

typedef struct {
    Edge *edges; size_t edgeCount;
    FillStyle *fills; size_t fillCount;
    LineStyle *lines; size_t lineCount;
} Shape;

typedef struct { int character; CGAffineTransform matrix; float mult[4], add[4]; int clipDepth; BOOL used; } Placed;

struct MHKSWF {
    uint8_t *data; size_t length;
    double xmin, ymin, xmax, ymax, rate;
    size_t frameCount;
    float background[3];
    NSMutableDictionary *shapes;   // id -> NSValue(Shape *)
    NSMutableDictionary *bitmaps;  // id -> CGImage (as CFTypeRef in an NSValue)
    NSMutableArray *frames;        // NSArray of NSData (Placed array indexed by sorted depth entries)
};

// MARK: bit reader
typedef struct { const uint8_t *d; size_t n, pos; int bit; } Bits;
static uint32_t ReadBits(Bits *b, int count)
{
    uint32_t v = 0;
    while (count--) {
        uint32_t bit = 0;
        if (b->pos < b->n)
            bit = (b->d[b->pos] >> (7 - b->bit)) & 1;
        v = v << 1 | bit;
        if (++b->bit == 8) { b->bit = 0; b->pos++; }
    }
    return v;
}
static int32_t ReadSigned(Bits *b, int count)
{
    if (!count) return 0;
    int32_t v = (int32_t)ReadBits(b, count);
    if (v & (1 << (count - 1))) v -= (int32_t)1 << count;
    return v;
}
static void Align(Bits *b) { if (b->bit) { b->bit = 0; b->pos++; } }
static uint8_t U8(Bits *b) { Align(b); return b->pos < b->n ? b->d[b->pos++] : 0; }
static uint16_t U16(Bits *b) { uint16_t lo = U8(b); return lo | U8(b) << 8; }

static CGAffineTransform ReadMatrix(Bits *b)
{
    Align(b);
    double sx = 1, sy = 1, r0 = 0, r1 = 0;
    if (ReadBits(b, 1)) { int n = (int)ReadBits(b, 5); sx = ReadSigned(b, n) / 65536.0; sy = ReadSigned(b, n) / 65536.0; }
    if (ReadBits(b, 1)) { int n = (int)ReadBits(b, 5); r0 = ReadSigned(b, n) / 65536.0; r1 = ReadSigned(b, n) / 65536.0; }
    int n = (int)ReadBits(b, 5);
    double tx = ReadSigned(b, n), ty = ReadSigned(b, n);
    Align(b);
    return CGAffineTransformMake(sx, r0, r1, sy, tx, ty);
}

static void ReadRect(Bits *b, double *x0, double *x1, double *y0, double *y1)
{
    int n = (int)ReadBits(b, 5);
    *x0 = ReadSigned(b, n); *x1 = ReadSigned(b, n); *y0 = ReadSigned(b, n); *y1 = ReadSigned(b, n);
    Align(b);
}

static void ReadColor(Bits *b, BOOL alpha, float *c)
{
    c[0] = U8(b) / 255.0f; c[1] = U8(b) / 255.0f; c[2] = U8(b) / 255.0f;
    c[3] = alpha ? U8(b) / 255.0f : 1.0f;
}

// MARK: shapes
static void ReadFillStyles(Bits *b, int version, Shape *shape)
{
    int count = U8(b);
    if (count == 0xff && version >= 2) count = U16(b);
    for (int i = 0; i < count; i++) {
        shape->fills = realloc(shape->fills, (shape->fillCount + 1) * sizeof(FillStyle));
        FillStyle *f = &shape->fills[shape->fillCount++];
        memset(f, 0, sizeof *f);
        f->matrix = CGAffineTransformIdentity;
        int type = U8(b);
        if (type == 0) {
            ReadColor(b, version >= 3, f->color);
        } else if (type == 0x10 || type == 0x12) {
            f->type = type == 0x10 ? 1 : 2;
            f->matrix = ReadMatrix(b);
            int stops = U8(b) & 15;
            for (int s = 0; s < stops; s++) {
                float ratio = U8(b) / 255.0f, color[4];
                ReadColor(b, version >= 3, color);
                if (s < 16) { f->stopRatio[s] = ratio; memcpy(f->stopColor[s], color, sizeof color); }
            }
            f->stops = MIN(stops, 16);
        } else if (type >= 0x40 && type <= 0x43) {
            f->type = 3;
            f->bitmap = U16(b);
            f->matrix = ReadMatrix(b);
        }
    }
}

static void ReadLineStyles(Bits *b, int version, Shape *shape)
{
    int count = U8(b);
    if (count == 0xff && version >= 2) count = U16(b);
    for (int i = 0; i < count; i++) {
        shape->lines = realloc(shape->lines, (shape->lineCount + 1) * sizeof(LineStyle));
        LineStyle *l = &shape->lines[shape->lineCount++];
        l->width = U16(b);
        ReadColor(b, version >= 3, l->color);
    }
}

static Shape *ReadShape(const uint8_t *data, size_t length, int version)
{
    Bits b = {data, length, 0, 0};
    U16(&b); // id
    double x0, x1, y0, y1;
    ReadRect(&b, &x0, &x1, &y0, &y1);
    Shape *shape = calloc(1, sizeof *shape);
    ReadFillStyles(&b, version, shape);
    ReadLineStyles(&b, version, shape);
    int fillBits = (int)ReadBits(&b, 4), lineBits = (int)ReadBits(&b, 4);
    int fillBase = 0, lineBase = 0, fill0 = 0, fill1 = 0, line = 0;
    Pt cur = {0, 0};
    size_t capacity = 0;
    for (;;) {
        if (b.pos >= b.n)
            break;
        if (ReadBits(&b, 1) == 0) {
            uint32_t flags = ReadBits(&b, 5);
            if (!flags)
                break;
            if (flags & 1) {
                int n = (int)ReadBits(&b, 5);
                cur.x = ReadSigned(&b, n); cur.y = ReadSigned(&b, n);
            }
            if (flags & 2) { int v = (int)ReadBits(&b, fillBits); fill0 = v ? fillBase + v : 0; }
            if (flags & 4) { int v = (int)ReadBits(&b, fillBits); fill1 = v ? fillBase + v : 0; }
            if (flags & 8) { int v = (int)ReadBits(&b, lineBits); line = v ? lineBase + v : 0; }
            if (flags & 16) {
                Align(&b);
                fillBase = (int)shape->fillCount;
                lineBase = (int)shape->lineCount;
                ReadFillStyles(&b, version, shape);
                ReadLineStyles(&b, version, shape);
                fillBits = (int)ReadBits(&b, 4); lineBits = (int)ReadBits(&b, 4);
            }
            continue;
        }
        Edge e;
        e.fill0 = fill0; e.fill1 = fill1; e.line = line;
        e.a = cur;
        BOOL straight = ReadBits(&b, 1);
        int n = (int)ReadBits(&b, 4) + 2;
        if (straight) {
            e.curve = NO;
            double dx = 0, dy = 0;
            if (ReadBits(&b, 1)) { dx = ReadSigned(&b, n); dy = ReadSigned(&b, n); }
            else if (ReadBits(&b, 1)) dy = ReadSigned(&b, n);
            else dx = ReadSigned(&b, n);
            e.b = (Pt){cur.x + dx, cur.y + dy};
            e.c = e.a;
        } else {
            e.curve = YES;
            double cx = ReadSigned(&b, n), cy = ReadSigned(&b, n), ax = ReadSigned(&b, n), ay = ReadSigned(&b, n);
            e.c = (Pt){cur.x + cx, cur.y + cy};
            e.b = (Pt){e.c.x + ax, e.c.y + ay};
        }
        cur = e.b;
        if (shape->edgeCount == capacity) {
            capacity = capacity ? capacity * 2 : 64;
            shape->edges = realloc(shape->edges, capacity * sizeof(Edge));
        }
        shape->edges[shape->edgeCount++] = e;
    }
    return shape;
}

static void FreeShape(Shape *shape)
{
    free(shape->edges); free(shape->fills); free(shape->lines); free(shape);
}

// MARK: parse
static CGImageRef ReadLossless(const uint8_t *data, size_t length, int version, uint16_t *idOut)
{
    Bits b = {data, length, 0, 0};
    *idOut = U16(&b);
    int format = U8(&b);
    size_t w = U16(&b), h = U16(&b);
    int colors = 0;
    if (format == 3) colors = U8(&b) + 1;
    if ((format != 3 && format != 5) || !w || !h)
        return NULL;
    uLongf size = (uLongf)(colors * 4 + (format == 3 ? ((w + 3) & ~3) * h : w * h * 4));
    uint8_t *raw = malloc(size);
    uLongf got = size;
    if (uncompress(raw, &got, data + b.pos, (uLong)(length - b.pos)) != Z_OK && got != size) { free(raw); return NULL; }
    uint8_t *out = malloc(w * h * 4);
    for (size_t y = 0; y < h; y++)
        for (size_t x = 0; x < w; x++) {
            uint8_t *o = out + (y * w + x) * 4;
            uint8_t a, r, g, bl;
            if (format == 3) {
                int index = raw[colors * 4 + y * ((w + 3) & ~3) + x];
                if (index >= colors) index = 0;
                const uint8_t *c = raw + index * 4; // R G B (A for lossless2)
                r = c[0]; g = c[1]; bl = c[2]; a = version >= 2 ? c[3] : 255;
                r = r * a / 255; g = g * a / 255; bl = bl * a / 255;
            } else {
                const uint8_t *c = raw + (y * w + x) * 4; // lossless: pad R G B; lossless2: A R G B
                if (version >= 2) { a = c[0]; r = c[1]; g = c[2]; bl = c[3]; }
                else { a = 255; r = c[1]; g = c[2]; bl = c[3]; }
            }
            o[0] = a; o[1] = r; o[2] = g; o[3] = bl;
        }
    free(raw);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGDataProviderRef provider = CGDataProviderCreateWithData(NULL, out, w * h * 4, NULL);
    CGImageRef image = CGImageCreate(w, h, 8, 32, w * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Big, provider, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(provider);
    CGColorSpaceRelease(space);
    // The provider does not own the buffer; copy the image so it can be released.
    CGContextRef copy = CGBitmapContextCreate(NULL, w, h, 8, w * 4, CGColorSpaceCreateDeviceRGB(), (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Big);
    CGContextDrawImage(copy, CGRectMake(0, 0, w, h), image);
    CGImageRef result = CGBitmapContextCreateImage(copy);
    CGContextRelease(copy);
    CGImageRelease(image);
    free(out);
    return result;
}

MHKSWF *MHKSWFCreate(const uint8_t *data, size_t length)
{
    if (length < 12 || memcmp(data, "FWS", 3))
        return NULL;
    MHKSWF *swf = calloc(1, sizeof *swf);
    swf->data = malloc(length);
    memcpy(swf->data, data, length);
    swf->length = length;
    int version = data[3];
    Bits b = {swf->data, length, 8, 0};
    ReadRect(&b, &swf->xmin, &swf->xmax, &swf->ymin, &swf->ymax);
    swf->rate = U16(&b) / 256.0;
    U16(&b); // frame count (counted again while reading)
    swf->shapes = [[NSMutableDictionary alloc] init];
    swf->bitmaps = [[NSMutableDictionary alloc] init];
    swf->frames = [[NSMutableArray alloc] init];
    NSMutableDictionary *display = [NSMutableDictionary dictionary]; // @(depth) -> NSData(Placed)
    size_t p = b.pos;
    for (;;) {
        if (p + 2 > length)
            break;
        uint16_t header = swf->data[p] | swf->data[p + 1] << 8;
        int tag = header >> 6;
        size_t tagLength = header & 63;
        p += 2;
        if (tagLength == 63) {
            if (p + 4 > length) break;
            tagLength = swf->data[p] | swf->data[p + 1] << 8 | swf->data[p + 2] << 16 | (size_t)swf->data[p + 3] << 24;
            p += 4;
        }
        if (p + tagLength > length)
            break;
        const uint8_t *body = swf->data + p;
        if (tag == 0)
            break;
        if (tag == 2 || tag == 22 || tag == 32) {
            Shape *shape = ReadShape(body, tagLength, tag == 2 ? 1 : tag == 22 ? 2 : 3);
            NSNumber *key = @(body[0] | body[1] << 8);
            [swf->shapes setObject:[NSValue valueWithPointer:shape] forKey:key];
        } else if (tag == 20 || tag == 36) {
            uint16_t id;
            CGImageRef image = ReadLossless(body, tagLength, tag == 20 ? 1 : 2, &id);
            if (image)
                [swf->bitmaps setObject:[NSValue valueWithPointer:image] forKey:@(id)];
        } else if (tag == 9 && tagLength >= 3) {
            for (int i = 0; i < 3; i++) swf->background[i] = body[i] / 255.0f;
        } else if (tag == 26) {
            Bits t = {body, tagLength, 0, 0};
            int flags = U8(&t);
            int depth = U16(&t);
            NSNumber *key = @(depth);
            Placed placed;
            NSData *old = [display objectForKey:key];
            if (old && (flags & 1))
                memcpy(&placed, [old bytes], sizeof placed);
            else {
                memset(&placed, 0, sizeof placed);
                placed.matrix = CGAffineTransformIdentity;
                for (int i = 0; i < 4; i++) placed.mult[i] = 1;
            }
            if (!(flags & 1) || !old)
                placed.character = -1;
            placed.used = YES;
            if (flags & 2) placed.character = U16(&t);
            if (flags & 4) placed.matrix = ReadMatrix(&t);
            if (flags & 8) {
                Align(&t);
                BOOL hasAdd = ReadBits(&t, 1), hasMult = ReadBits(&t, 1);
                int n = (int)ReadBits(&t, 4);
                if (hasMult) for (int i = 0; i < 4; i++) placed.mult[i] = ReadSigned(&t, n) / 256.0f;
                if (hasAdd) for (int i = 0; i < 4; i++) placed.add[i] = ReadSigned(&t, n) / 255.0f;
                Align(&t);
            }
            if (flags & 0x10) U16(&t);
            if (flags & 0x20) { while (U8(&t)) ; }
            if (flags & 0x40) placed.clipDepth = U16(&t);
            [display setObject:[NSData dataWithBytes:&placed length:sizeof placed] forKey:key];
        } else if (tag == 28 && tagLength >= 2) {
            [display removeObjectForKey:@(body[0] | body[1] << 8)];
        } else if (tag == 1) {
            // Freeze the display list: depths ascending, as {depth, Placed} records.
            NSMutableData *frame = [NSMutableData data];
            for (NSNumber *depth in [[display allKeys] sortedArrayUsingSelector:@selector(compare:)]) {
                int d = [depth intValue];
                [frame appendBytes:&d length:sizeof d];
                [frame appendData:[display objectForKey:depth]];
            }
            [swf->frames addObject:frame];
        }
        p += tagLength;
    }
    (void)version;
    swf->frameCount = [swf->frames count];
    if (!swf->frameCount) { MHKSWFFree(swf); return NULL; }
    return swf;
}

void MHKSWFFree(MHKSWF *swf)
{
    if (!swf)
        return;
    for (NSValue *v in [swf->shapes allValues])
        FreeShape([v pointerValue]);
    for (NSValue *v in [swf->bitmaps allValues])
        CGImageRelease([v pointerValue]);
    [swf->shapes release];
    [swf->bitmaps release];
    [swf->frames release];
    free(swf->data);
    free(swf);
}

size_t MHKSWFFrameCount(const MHKSWF *swf) { return swf->frameCount; }
double MHKSWFFrameRate(const MHKSWF *swf) { return swf->rate; }
void MHKSWFSize(const MHKSWF *swf, double *w, double *h)
{
    if (w) *w = (swf->xmax - swf->xmin) / 20;
    if (h) *h = (swf->ymax - swf->ymin) / 20;
}
void MHKSWFBackground(const MHKSWF *swf, double *r, double *g, double *b)
{
    if (r) *r = swf->background[0];
    if (g) *g = swf->background[1];
    if (b) *b = swf->background[2];
}

// MARK: drawing
static void Transform(const Placed *p, const float *c, float *out)
{
    for (int i = 0; i < 4; i++) {
        float v = c[i] * p->mult[i] + p->add[i];
        out[i] = v < 0 ? 0 : v > 1 ? 1 : v;
    }
}

static BOOL Same(Pt a, Pt b) { return fabs(a.x - b.x) < 0.5 && fabs(a.y - b.y) < 0.5; }

// Chains the edges drawn for one style into closed subpaths. reverse[i] says the edge is used backwards.
static CGPathRef BuildFillPath(Edge *edges, size_t count, int style)
{
    typedef struct { Pt a, c, b; BOOL curve; BOOL used; } Seg;
    Seg *segs = malloc(count * sizeof(Seg) ?: 1);
    size_t n = 0;
    for (size_t i = 0; i < count; i++) {
        Edge *e = &edges[i];
        if (e->fill1 == style && e->fill0 != style)
            segs[n++] = (Seg){e->a, e->c, e->b, e->curve, NO};
        else if (e->fill0 == style && e->fill1 != style)
            segs[n++] = (Seg){e->b, e->c, e->a, e->curve, NO};
    }
    CGMutablePathRef path = CGPathCreateMutable();
    for (size_t i = 0; i < n; i++) {
        if (segs[i].used)
            continue;
        Pt start = segs[i].a;
        CGPathMoveToPoint(path, NULL, start.x, start.y);
        size_t cur = i;
        for (;;) {
            Seg *s = &segs[cur];
            s->used = YES;
            if (s->curve)
                CGPathAddQuadCurveToPoint(path, NULL, s->c.x, s->c.y, s->b.x, s->b.y);
            else
                CGPathAddLineToPoint(path, NULL, s->b.x, s->b.y);
            if (Same(s->b, start))
                break;
            size_t next = n;
            for (size_t j = 0; j < n; j++)
                if (!segs[j].used && Same(segs[j].a, s->b)) { next = j; break; }
            if (next == n)
                break;
            cur = next;
        }
        CGPathCloseSubpath(path);
    }
    free(segs);
    return path;
}

static void SetColor(CGContextRef ctx, const float *c, BOOL stroke)
{
    CGFloat v[4] = {c[0], c[1], c[2], c[3]};
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGColorRef color = CGColorCreate(space, v);
    if (stroke) CGContextSetStrokeColorWithColor(ctx, color); else CGContextSetFillColorWithColor(ctx, color);
    CGColorRelease(color);
    CGColorSpaceRelease(space);
}

static void DrawShape(const MHKSWF *swf, Shape *shape, const Placed *placed, CGContextRef ctx, double scale, BOOL clipOnly)
{
    for (size_t s = 0; s < shape->fillCount; s++) {
        CGPathRef path = BuildFillPath(shape->edges, shape->edgeCount, (int)s + 1);
        if (CGPathIsEmpty(path)) { CGPathRelease(path); continue; }
        FillStyle *f = &shape->fills[s];
        CGContextSaveGState(ctx);
        CGContextAddPath(ctx, path);
        if (clipOnly) {
            // The clip is the union of the fills: gather their paths, clip once below.
            CGContextRestoreGState(ctx);
            CGContextAddPath(ctx, path);
            CGPathRelease(path);
            continue;
        }
        if (f->type == 0) {
            float c[4];
            Transform(placed, f->color, c);
            SetColor(ctx, c, NO);
            CGContextFillPath(ctx);
        } else if (f->type == 1 || f->type == 2) {
            CGContextClip(ctx);
            CGContextConcatCTM(ctx, f->matrix);
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGFloat comps[16 * 4], locs[16];
            for (int i = 0; i < f->stops; i++) {
                float c[4];
                Transform(placed, f->stopColor[i], c);
                for (int k = 0; k < 4; k++) comps[i * 4 + k] = c[k];
                locs[i] = f->stopRatio[i];
            }
            CGGradientRef gradient = f->stops >= 2 ? CGGradientCreateWithColorComponents(space, comps, locs, f->stops) : NULL;
            if (gradient) {
                CGGradientDrawingOptions opts = kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation;
                if (f->type == 1)
                    CGContextDrawLinearGradient(ctx, gradient, CGPointMake(-16384, 0), CGPointMake(16384, 0), opts);
                else
                    CGContextDrawRadialGradient(ctx, gradient, CGPointZero, 0, CGPointZero, 16384, opts);
                CGGradientRelease(gradient);
            }
            CGColorSpaceRelease(space);
        } else {
            NSValue *image = [swf->bitmaps objectForKey:@(f->bitmap)];
            if (image) {
                CGImageRef bitmap = [image pointerValue];
                CGContextClip(ctx);
                CGContextConcatCTM(ctx, f->matrix);
                CGContextTranslateCTM(ctx, 0, CGImageGetHeight(bitmap));
                CGContextScaleCTM(ctx, 1, -1);
                CGContextSetAlpha(ctx, placed->mult[3]);
                CGContextDrawImage(ctx, CGRectMake(0, 0, CGImageGetWidth(bitmap), CGImageGetHeight(bitmap)), bitmap);
            }
        }
        CGContextRestoreGState(ctx);
        CGPathRelease(path);
    }
    if (clipOnly) {
        CGContextClip(ctx);
        return;
    }
    for (size_t l = 0; l < shape->lineCount; l++) {
        CGMutablePathRef path = CGPathCreateMutable();
        for (size_t i = 0; i < shape->edgeCount; i++) {
            Edge *e = &shape->edges[i];
            if (e->line != (int)l + 1)
                continue;
            CGPathMoveToPoint(path, NULL, e->a.x, e->a.y);
            if (e->curve) CGPathAddQuadCurveToPoint(path, NULL, e->c.x, e->c.y, e->b.x, e->b.y);
            else CGPathAddLineToPoint(path, NULL, e->b.x, e->b.y);
        }
        if (!CGPathIsEmpty(path)) {
            float c[4];
            Transform(placed, shape->lines[l].color, c);
            SetColor(ctx, c, YES);
            CGContextSetLineWidth(ctx, shape->lines[l].width > 0 ? shape->lines[l].width : 20 / MAX(scale, 0.01));
            CGContextSetLineCap(ctx, kCGLineCapRound);
            CGContextSetLineJoin(ctx, kCGLineJoinRound);
            CGContextAddPath(ctx, path);
            CGContextStrokePath(ctx);
        }
        CGPathRelease(path);
    }
}

void MHKSWFDrawFrame(const MHKSWF *swf, size_t frame, CGContextRef ctx, double scale)
{
    if (frame >= swf->frameCount)
        return;
    NSData *list = [swf->frames objectAtIndex:frame];
    const uint8_t *bytes = [list bytes];
    size_t record = sizeof(int) + sizeof(Placed), count = [list length] / record;
    double height = (swf->ymax - swf->ymin) / 20 * scale;
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, 0, height);
    CGContextScaleCTM(ctx, scale / 20, -scale / 20);
    CGContextTranslateCTM(ctx, -swf->xmin, -swf->ymin);
    int clipEnd[16], clipDepthCount = 0;
    for (size_t i = 0; i < count; i++) {
        int depth;
        Placed placed;
        memcpy(&depth, bytes + i * record, sizeof depth);
        memcpy(&placed, bytes + i * record + sizeof depth, sizeof placed);
        while (clipDepthCount && depth > clipEnd[clipDepthCount - 1]) {
            CGContextRestoreGState(ctx);
            clipDepthCount--;
        }
        NSValue *value = placed.character >= 0 ? [swf->shapes objectForKey:@(placed.character)] : nil;
        if (!value)
            continue;
        CGContextSaveGState(ctx);
        CGContextConcatCTM(ctx, placed.matrix);
        if (placed.clipDepth && clipDepthCount < 16) {
            DrawShape(swf, [value pointerValue], &placed, ctx, scale, YES);
            // Keep the clip: pop the extra save made above only when the clip ends.
            clipEnd[clipDepthCount++] = placed.clipDepth;
            continue;
        }
        DrawShape(swf, [value pointerValue], &placed, ctx, scale, NO);
        CGContextRestoreGState(ctx);
    }
    while (clipDepthCount--)
        CGContextRestoreGState(ctx);
    CGContextRestoreGState(ctx);
}
