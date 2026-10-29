// The Save / Open panel accessories: RExportAccessoryViewController, RImportSoundAccessoryViewController,
// RImportFromGarageBandAccessoryViewController and RSaveAsTemplateAccesseryViewController.
#import <Cocoa/Cocoa.h>

// Export: a file type popup (name -> type) with Include 3D, Reduce Movie Size and Add to iTunes checkboxes.
// Movie settings (reduce, iTunes) are enabled only while the movie type is chosen; Include 3D only for dialog types 12 and 13
// (movies) and is cleared and greyed otherwise; the dialog types 2-3 only have the movie settings.
@interface KPExportAccessory : NSObject
- (instancetype)initWithTypes:(NSDictionary *)types movieType:(id)movieType dialogType:(int)dialogType;
- (NSView *)view;
- (void)selectTypeTitle:(NSString *)title;      // popUpButtonDidPressed:
- (void)setInclude3D:(BOOL)on;
- (void)setReduceMovieSize:(BOOL)on;
- (void)setAddToITunes:(BOOL)on;
- (BOOL)isInclude3DEnabled;
- (BOOL)isMovieSettingsEnabled;
- (NSDictionary *)outputOptions;                // include3D, reduceMovieSize, addToITunes, type
@end

// Import Sound: add-to-library checkbox and a type filter popup ("All Available" first).
@interface KPImportSoundAccessory : NSObject
- (instancetype)initWithPanel:(NSOpenPanel *)panel types:(NSDictionary *)types;
- (NSView *)view;
- (void)selectTypeAtIndex:(NSInteger)index;
- (void)setAddToLibrary:(BOOL)on;
- (NSDictionary *)outputOptions;
@end

// Import from GarageBand and Save as Template: one checkbox each.
@interface KPCheckboxAccessory : NSObject
+ (instancetype)garageBandAccessory;            // "Add to My Sounds library when importing"
+ (instancetype)saveAsTemplateAccessory;        // "Add to Idea Machine"
- (NSView *)view;
- (void)setChecked:(BOOL)on;
- (NSDictionary *)outputOptions;                // addToLibrary / addToIdeaMachine
@end
