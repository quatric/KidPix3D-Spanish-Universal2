// Where the original's data lives, read from KPD3.cfg as the original reads it. The port's code names its files in the layout
// of 2.2.4 (English), from which it was reconstructed: that edition keeps its localized data in Resources/en.lproj (en.lproj/Data, en.lproj/KPD3.cfg, en.lproj/Libraries,
// en.lproj/Idea Machine) and the rest in Resources/Data, while the Spanish Edition (2.2.2, com.mackiev.kidpix3d.es) is
// single-language: Resources/Data, Resources/KPD3.cfg, Resources/Bibliotecas/<Caricaturas, Estampillas...>, Resources/Máquina de Ideas.
//
// The original builds these paths from the [LoginlessDirectoryOrganization] section of KPD3.cfg (the [DirectoryOrganization]
// one with logins): values such as DataPath = "$(ApplicationResourcesPath)/Data", where $(NAME) is another key of the
// section or one of the SYS_* names the path object fills in at start-up (FUN_0017a5f6: SYS_BUNDLE_RESORCES_PATH from
// CFBundleCopyResourcesDirectoryURL, SYS_BUNDLE_DISPLAY_NAME, and the FSFindFolder folders). Keys a cfg lacks fall back as
// the Spanish cfg implies: the NonLocalized variants of 2.2.4 (ApplicationNonLocalizedResourcesPath, DataNonLocalizedPath,
// CommonNonLocalized<Kind>Dirname...) are the localized ones there.
#import <Foundation/Foundation.h>

// The original's KPD3.cfg under `resources` (the app's Contents/Resources): the localized folder's, else the one at the top.
NSString *KPConfigFilePath(NSString *resources);

// The value of a [LoginlessDirectoryOrganization] key with every $(NAME) expanded, or nil.
NSString *KPCfgPath(NSString *resources, NSString *key);

// The edition's localized resource folder (en.lproj, English.lproj, Spanish.lproj, es.lproj... the first that exists and
// holds Localizable.strings), or `resources` itself.
NSString *KPLocalizedFolder(NSString *resources);

// Maps a path written for the 2.2.4 layout, relative to `resources`, onto this edition's:
//   en.lproj/KPD3.cfg           -> KPConfigFilePath
//   en.lproj/Data/...           -> $(DataPath)/...
//   Data/...                    -> $(DataNonLocalizedPath)/..., else $(DataPath)/...
//   en.lproj/Libraries[/<kind>] -> $(InternalLibraryLocationPath)/$(CommonLibraryDirname)[/<that kind's Common...Dirname>]
//   en.lproj/Idea Machine       -> $(ApplicationResourcesPath)/$(CommonIdeaGenDirname)
//   en.lproj/Kid Pix User Guide.pdf -> the localized folder's user guide (the PDF in it)
//   en.lproj/<anything else>    -> the localized folder's <anything else>
// Anything else is `resources`/`relative` unchanged. With the 2.2.4 cfg each of these is the path as written.
NSString *KPResourcePath(NSString *resources, NSString *relative);
const char *KPResourceFSPath(const char *resources, const char *relative);   // the same, as a file system path (autoreleased)

// The folder name of a kind of library (Backgrounds, Sounds, Stamps, Stickers, Toons, Movies, Frames, the 2.2.4 names) in
// this edition: CommonNonLocalized<kind>Dirname when `nonLocalized` and the cfg has it, else Common<kind>Dirname, else `kind`.
NSString *KPLibraryKindDirname(NSString *resources, NSString *kind, BOOL nonLocalized);

// Forgets what was read (for tests that switch editions).
void KPPathsReset(void);

// The text the original shows for a key of its Localizable.strings (the edition's localized folder under KP3D_RESOURCES, else the app's
// Resources): RDlgWarnings.AboutToCreateNew, "Cancel", "Don't Save"... `fallback` (the 2.2.4 English) when the key is missing.
NSString *KPLocalized(NSString *key, NSString *fallback);
