// RChooseFileDialogController: the Idea Machine's "choose a file" list; the files of one folder, with the picture
// stored in a selected template shown beside the list.
#import <Cocoa/Cocoa.h>

@interface KPChooseFileDialog : NSObject <NSTableViewDataSource, NSTableViewDelegate>
- (instancetype)initWithTitle:(NSString *)title searchDirectory:(NSURL *)directory;
- (NSArray *)fileNamesList;                         // names in the folder, read once
- (NSURL *)selectedFileURL;                         // nil until a file is chosen
- (NSImage *)imageFromTemplateFileAtURL:(NSURL *)url;   // the file's tBMP 2 at 290 x 216, nil when it has none
- (NSDictionary *)outputOptions;                    // @{@"selectedFileURL": url} (empty when nothing is selected)
- (NSWindow *)window;
- (NSInteger)runModal;                              // 1 after Open, 0 after Cancel
- (void)selectRow:(NSInteger)row;
- (void)open:(id)sender;
- (void)cancel:(id)sender;
@end
