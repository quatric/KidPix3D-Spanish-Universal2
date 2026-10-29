// The first slice of the QuickTime movie shim over AVFoundation (the engine imports about 150 Movie, Track and Media calls, see `nm -u`):
// NewMovieFromFile, GetMovieDuration and GetMovieTimeScale, GetMovieNaturalBoundsRect, SetMovieBox, SetMovieGWorld, SetMovieTimeValue,
// MoviesTask (draws the frame at the current time into the GWorld) and the track counts by type. Times are QuickTime time values in the
// movie's time scale (600 here, QuickTime's default for new movies).
#ifndef QDMOVIE_H
#define QDMOVIE_H
#include "QDGWorld.h"

#ifdef __cplusplus
extern "C" {
#endif

enum { QDMovieNoErr = 0, QDMovieParamErr = -50, QDMovieNoMovie = -2010, QDMovieIOErr = -36 };
enum { QDMovieTimeScale = 600 };
#ifndef QD_FOURCC
#define QD_FOURCC(a, b, c, d) (((uint32_t)(a) << 24) | ((uint32_t)(b) << 16) | ((uint32_t)(c) << 8) | (uint32_t)(d))
#endif

typedef struct QDMovie QDMovie;

QDMovie *QDMovieOpenFile(const char *path);        // NewMovieFromFile: NULL when AVFoundation cannot read the file
void QDMovieDispose(QDMovie *movie);              // DisposeMovie
int32_t QDMovieGetTimeScale(const QDMovie *movie);
int32_t QDMovieGetDuration(const QDMovie *movie); // in the time scale
int QDMovieGetNaturalBounds(const QDMovie *movie, QDRect *bounds);   // (0, 0, width, height) of the first video track
// The number of tracks of a media type: 'vide', 'soun' (others count 0), GetMovieIndTrackType's count.
int QDMovieTrackCount(const QDMovie *movie, uint32_t mediaType);
int QDMovieSetBox(QDMovie *movie, const QDRect *box);    // where the frame is drawn in the GWorld (default: the natural bounds)
int QDMovieSetGWorld(QDMovie *movie, QDGWorld *world);
int QDMovieSetTime(QDMovie *movie, int32_t timeValue);   // clamped to 0...duration
int32_t QDMovieGetTime(const QDMovie *movie);
// MoviesTask: draws the video frame at the current time, scaled into the box, over the GWorld. movieNoMovie... paramErr without a GWorld.
int QDMovieTask(QDMovie *movie);

#ifdef __cplusplus
}
#endif
#endif
