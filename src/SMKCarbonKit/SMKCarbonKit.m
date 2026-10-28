#import "SMKCarbonKit.h"
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

static void ReleaseBuffer(void *info, const void *data, size_t size)
{
    free((void *)data);
}

CGImageRef CGImageCreateWithAlphaInfo(CFURLRef url, CGImageAlphaInfo alphaInfo)
{
    if (!url)
        return NULL;
    CGImageSourceRef source = CGImageSourceCreateWithURL(url, NULL);
    if (!source)
        return NULL;
    CGImageRef image = CGImageSourceCreateImageAtIndex(source, 0, NULL);
    CFRelease(source);
    if (!image)
        return NULL;

    CGImageAlphaInfo native = CGImageGetAlphaInfo(image);
    BOOL opaque = native == kCGImageAlphaNone || native == kCGImageAlphaNoneSkipFirst || native == kCGImageAlphaNoneSkipLast;
    CGImageAlphaInfo result = opaque ? kCGImageAlphaNoneSkipFirst : alphaInfo;

    size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image);
    size_t rowBytes = width * 4;
    uint8_t *buffer = calloc(rowBytes * height ?: 1, 1);
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGImageAlphaInfo drawInfo = result == kCGImageAlphaFirst ? kCGImageAlphaPremultipliedFirst : result;
    CGContextRef context = CGBitmapContextCreate(buffer, width, height, 8, rowBytes, space, (CGBitmapInfo)drawInfo | kCGBitmapByteOrder32Big);
    if (!context || !buffer) {
        free(buffer);
        CGColorSpaceRelease(space);
        CGContextRelease(context);
        CGImageRelease(image);
        return NULL;
    }
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), image);
    CGContextRelease(context);
    CGImageRelease(image);

    if (result == kCGImageAlphaFirst) {
        for (size_t i = 0; i < width * height; i++) {
            uint8_t *p = buffer + i * 4;
            if (p[0] && p[0] != 255)
                for (int c = 1; c < 4; c++)
                    p[c] = (uint8_t)MIN(255, (p[c] * 255 + p[0] / 2) / p[0]);
        }
    }
    CGDataProviderRef provider = CGDataProviderCreateWithData(NULL, buffer, rowBytes * height, ReleaseBuffer);
    CGImageRef out = CGImageCreate(width, height, 8, 32, rowBytes, space, (CGBitmapInfo)result | kCGBitmapByteOrder32Big, provider, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(provider);
    CGColorSpaceRelease(space);
    return out;
}

CGImageRef SMKCGImageCreateWithURL(CFURLRef url) { return CGImageCreateWithAlphaInfo(url, kCGImageAlphaFirst); }
CGImageRef SMKCGImageCreatePremultipliedWithURL(CFURLRef url) { return CGImageCreateWithAlphaInfo(url, kCGImageAlphaPremultipliedFirst); }
CGImageRef SMKCGImageCreateNoAlphaWithURL(CFURLRef url) { return CGImageCreateWithAlphaInfo(url, kCGImageAlphaNoneSkipFirst); }

static CGImageRef CreateWithPath(CFStringRef path, CGImageAlphaInfo alphaInfo)
{
    CFURLRef url = CFURLCreateWithFileSystemPath(kCFAllocatorDefault, path, kCFURLPOSIXPathStyle, false);
    if (!url)
        return NULL;
    CGImageRef image = CGImageCreateWithAlphaInfo(url, alphaInfo);
    CFRelease(url);
    return image;
}

CGImageRef SMKCGImageCreateWithPath(CFStringRef path) { return CreateWithPath(path, kCGImageAlphaFirst); }
CGImageRef SMKCGImageCreatePremultipliedWithPath(CFStringRef path) { return CreateWithPath(path, kCGImageAlphaPremultipliedFirst); }
CGImageRef SMKCGImageCreateNoAlphaWithPath(CFStringRef path) { return CreateWithPath(path, kCGImageAlphaNoneSkipFirst); }

CFMutableArrayRef SMKCopyImagesWithExtensionAtURL(CFStringRef extension, CFURLRef folder)
{
    CFMutableArrayRef images = CFArrayCreateMutable(kCFAllocatorDefault, 0, &kCFTypeArrayCallBacks);
    @autoreleasepool {
        NSString *path = [(NSURL *)folder path];
        // Files only, in directory order like the catalog iterator.
        for (NSString *name in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:path error:NULL]) {
            NSString *file = [path stringByAppendingPathComponent:name];
            BOOL isFolder = NO;
            if (![[NSFileManager defaultManager] fileExistsAtPath:file isDirectory:&isFolder] || isFolder)
                continue;
            if ([[name pathExtension] compare:(NSString *)extension] != NSOrderedSame)
                continue;
            CGImageRef image = SMKCGImageCreatePremultipliedWithPath((CFStringRef)file);
            if (image) {
                CFArrayAppendValue(images, image);
                CGImageRelease(image);
            }
        }
    }
    return images;
}
