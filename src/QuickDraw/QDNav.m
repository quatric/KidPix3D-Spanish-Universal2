#import <Cocoa/Cocoa.h>
#import "../App/KPSheet.h"
#include <string.h>
#include <libgen.h>
#include "QDNav.h"

static QDNavChooser chooser;

void QDNavSetChooser(QDNavChooser c) { chooser = c; }

void QDNavDefaultOptions(QDNavOptions *o) { memset(o, 0, sizeof *o); }

static NSView *pendingAccessory;
void QDNavSetAccessoryView(void *view) { pendingAccessory = (NSView *)view; }

static int ask(int put, const QDNavOptions *o, char *path, size_t size)
{
    NSView *accessory = pendingAccessory;
    pendingAccessory = nil;
    if (chooser) return chooser(put, o, path, size);
    __block int ok = 0;
    void (^run)(void) = ^{
        NSString *title = [NSString stringWithUTF8String:o->title];
        NSString *message = [NSString stringWithUTF8String:o->message];
        if (put) {
            NSSavePanel *panel = [NSSavePanel savePanel];
            if ([title length]) panel.title = title;
            if ([message length]) panel.message = message;
            if (accessory) panel.accessoryView = accessory;
            if (o->defaultName[0]) panel.nameFieldStringValue = [NSString stringWithUTF8String:o->defaultName];
            if (KPRunSavePanel(panel) == NSModalResponseOK && panel.URL) { strncpy(path, [[panel.URL path] fileSystemRepresentation], size - 1); path[size - 1] = 0; ok = 1; }
        } else {
            NSOpenPanel *panel = [NSOpenPanel openPanel];
            panel.canChooseFiles = YES; panel.canChooseDirectories = NO; panel.allowsMultipleSelection = NO;
            if (accessory) panel.accessoryView = accessory;
            if ([title length]) panel.title = title;
            if ([message length]) panel.message = message;
            if (o->fileExtensionCount > 0) {
                NSMutableArray *types = [NSMutableArray array];
                for (int i = 0; i < o->fileExtensionCount && i < 8; i++) [types addObject:[NSString stringWithUTF8String:o->fileExtensions[i]]];
                #pragma clang diagnostic push
                #pragma clang diagnostic ignored "-Wdeprecated-declarations"
                panel.allowedFileTypes = types;
                #pragma clang diagnostic pop
            }
            if (KPRunSavePanel(panel) == NSModalResponseOK && [panel.URLs count]) { strncpy(path, [[panel.URLs[0] path] fileSystemRepresentation], size - 1); path[size - 1] = 0; ok = 1; }
        }
    };
    if ([NSThread isMainThread]) run(); else dispatch_sync(dispatch_get_main_queue(), run);
    return ok;
}

// A chosen path as an FSSpec: its folder gets a directory ID, the spec holds the last part.
static int16_t specFor(const char *path, QDFSSpec *spec)
{
    char copy[1100], folder[1100];
    strncpy(copy, path, sizeof copy - 1); copy[sizeof copy - 1] = 0;
    strncpy(folder, dirname(copy), sizeof folder - 1); folder[sizeof folder - 1] = 0;
    strncpy(copy, path, sizeof copy - 1);
    int32_t dir = QDFSRegisterDir(folder);
    if (!dir) return QDNavParamErr;
    int16_t e = QDFSMakeFSSpec(0, dir, basename(copy), spec);
    return e == QDFileFNFErr ? QDNavNoErr : e;   // a save may name a new file
}

int16_t QDNavGetFile(const QDNavOptions *o, QDFSSpec *spec)
{
    if (!o || !spec) return QDNavParamErr;
    char path[1100];
    if (!ask(0, o, path, sizeof path)) return QDNavUserCanceled;
    QDFSSpec s;
    int16_t e = specFor(path, &s);
    if (e) return e;
    char check[1536];
    QDFSSpecPath(&s, check, sizeof check);
    if (access(check, F_OK) != 0) return QDFileFNFErr;   // an open dialog answers with a file that exists
    *spec = s;
    return QDNavNoErr;
}

int16_t QDNavPutFile(const QDNavOptions *o, QDFSSpec *spec)
{
    if (!o || !spec) return QDNavParamErr;
    char path[1100];
    if (!ask(1, o, path, sizeof path)) return QDNavUserCanceled;
    return specFor(path, spec);
}
