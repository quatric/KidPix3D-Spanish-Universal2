// The tMOV resources of the Movies libraries are complete QuickTime files; this hands
// them to AVFoundation.
#import <AVFoundation/AVFoundation.h>
#include "MHK.h"

// Writes movie id of the archive to a new file in the temporary folder and returns an asset
// for it, or nil. The file is named after the archive and id and removed again with MHKMovieRemoveFile.
AVURLAsset *MHKMovieCreateAsset(MHKArchive *archive, const char *archivePath, uint16_t movieID);
void MHKMovieRemoveFile(AVURLAsset *asset);
// The tATX title of the movie, or nil.
NSString *MHKMovieTitle(MHKArchive *archive, uint16_t movieID);
