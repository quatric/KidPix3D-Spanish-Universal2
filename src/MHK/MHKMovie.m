#import "MHKMovie.h"

AVURLAsset *MHKMovieCreateAsset(MHKArchive *archive, const char *archivePath, uint16_t movieID)
{
    size_t length = 0;
    const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'M', 'O', 'V'), movieID, &length);
    if (!data || length < 12 || memcmp(data + 4, "ftyp", 4))
        return nil;
    NSString *name = [[[NSString stringWithUTF8String:archivePath] lastPathComponent] stringByDeletingPathExtension];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"kp3d-%@-%u.mov", name, movieID]];
    NSData *file = [NSData dataWithBytesNoCopy:(void *)data length:length freeWhenDone:NO];
    if (![file writeToFile:path atomically:YES])
        return nil;
    return [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path] options:nil];
}

void MHKMovieRemoveFile(AVURLAsset *asset)
{
    [[NSFileManager defaultManager] removeItemAtURL:[asset URL] error:NULL];
}

NSString *MHKMovieTitle(MHKArchive *archive, uint16_t movieID)
{
    size_t length = 0;
    const uint8_t *data = MHKArchiveResourceData(archive, MHK_TYPE('t', 'A', 'T', 'X'), movieID, &length);
    if (!data || !length)
        return nil;
    return [[[NSString alloc] initWithBytes:data length:length encoding:NSMacOSRomanStringEncoding] autorelease];
}
