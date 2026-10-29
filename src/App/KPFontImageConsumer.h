// RFontImageConsumer: renders each font's name in that font into a preview image on a background queue, filling a shared cache.
#import <Cocoa/Cocoa.h>

@protocol KPFontImageConsumerDelegate <NSObject>
@optional
- (void)providingDidSucceeded:(id)consumer;                         // every font has an image
- (void)corruptedFontWithName:(NSString *)name;                     // the font could not be drawn
@end

@interface KPFontImageConsumer : NSObject
- (instancetype)initWithDelegate:(id<KPFontImageConsumerDelegate>)delegate fontsCache:(NSMutableDictionary *)cache fontsDescriptions:(NSArray *)descriptions;
- (void)addFontDescription:(NSString *)fontName;
- (void)setFontDelegate:(id<KPFontImageConsumerDelegate>)delegate;
- (void)run;                                                         // starts filling in the background
- (BOOL)isInProgress;
- (BOOL)isFillSucceeded;
- (BOOL)waitForSuccess;                                              // blocks until the run ends; YES when every font succeeded
@end
