// Image loading of SMKCarbonKit. The original imports files through
// QuickTime graphics importers into a 32 bit ARGB buffer; this uses ImageIO.
#import <CoreGraphics/CoreGraphics.h>
#import <CoreFoundation/CoreFoundation.h>

#ifdef __cplusplus
extern "C" {
#endif

// An ARGB image of the file. alphaInfo is the kCGImageAlpha* the caller wants;
// images that have no alpha always come back as kCGImageAlphaNoneSkipFirst.
// kCGImageAlphaFirst (not premultiplied) is made by undoing the premultiplication.
CGImageRef CGImageCreateWithAlphaInfo(CFURLRef url, CGImageAlphaInfo alphaInfo);

CGImageRef SMKCGImageCreateWithURL(CFURLRef url);              // kCGImageAlphaFirst
CGImageRef SMKCGImageCreatePremultipliedWithURL(CFURLRef url); // kCGImageAlphaPremultipliedFirst
CGImageRef SMKCGImageCreateNoAlphaWithURL(CFURLRef url);       // kCGImageAlphaNoneSkipFirst
CGImageRef SMKCGImageCreateWithPath(CFStringRef path);
CGImageRef SMKCGImageCreatePremultipliedWithPath(CFStringRef path);
CGImageRef SMKCGImageCreateNoAlphaWithPath(CFStringRef path);

// A CFArray (retained by CFArrayCreateMutable, entries retained) of the premultiplied
// images of every file in the folder whose path extension equals extension.
CFMutableArrayRef SMKCopyImagesWithExtensionAtURL(CFStringRef extension, CFURLRef folder);

#ifdef __cplusplus
}
#endif
