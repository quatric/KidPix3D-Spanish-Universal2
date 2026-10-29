#import "KPHighlightButton.h"

@implementation KPHighlightButton {
    NSImage *_originalImage, *_highlightImage;
    NSTrackingArea *_area;
}

- (NSImage *)highlightImage { return _highlightImage; }

- (void)setHighlightImage:(NSImage *)image
{
    if (image == _highlightImage) return;
    [_highlightImage release];
    _highlightImage = [image retain];
}

// The image set from outside is the resting one; hovering swaps it, leaving restores it.
- (void)setImage:(NSImage *)image
{
    [_originalImage release];
    _originalImage = [image retain];
    [super setImage:image];
}

- (void)resetCursorRects
{
    [super resetCursorRects];
    if (_area) [self removeTrackingArea:_area];
    [_area release];
    _area = [[NSTrackingArea alloc] initWithRect:self.bounds options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways owner:self userInfo:nil];
    [self addTrackingArea:_area];
}

- (void)mouseEntered:(NSEvent *)e
{
    if (_highlightImage && self.isEnabled) [super setImage:_highlightImage];
}

- (void)mouseExited:(NSEvent *)e
{
    if (_originalImage) [super setImage:_originalImage];
}

- (void)dealloc
{
    [_originalImage release]; [_highlightImage release]; [_area release];
    [super dealloc];
}

@end
