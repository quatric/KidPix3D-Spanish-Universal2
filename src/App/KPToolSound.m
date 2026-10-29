#import "KPToolSound.h"
#import "KPSoundPlayer.h"
#import "../Effects/KPConfig.h"
#import "../MHK/MHK.h"

static const double kDirectionDistance = 24;     // bitmap pixels of travel before a direction sound is chosen

@implementation KPToolSound {
    NSString *_path;
    KPConfig *_config;
    MHKArchive *_archive;
    KPSoundPlayer *_loopPlayer, *_onePlayer;
    void (^_play)(uint16_t, BOOL);
    void (^_stopLoop)(void);
    BOOL _active, _continuous;
    int _start, _loop, _stop, _dir[4];           // north, south, east, west
    double _dx, _dy;
    int _lastDirection;
}

+ (NSString *)sectionForTool:(KPTool)tool custom:(int)custom
{
    switch (tool) {
    case KPToolMarker: return @"MarkerSnd";
    case KPToolCrayon: return @"CrayonSnd";
    case KPToolChalk: return @"ChalkSnd";
    case KPToolAirbrush: return @"AirbrushSnd";
    case KPToolBristle: return @"BristleBrushSnd";
    case KPToolExtrusion: return @"ExtrusionBrushSnd";
    case KPToolDrippy: return @"DrippySnd";
    case KPToolBlur: return @"BlurBrushSnd";
    case KPToolGarland: return @"GarlandSnd";
    case KPToolLeakyPen: return @"LeakyPenSnd";
    case KPToolScratchyPen: return @"ScratchyPenSnd";
    case KPToolLoopingLine: return @"LoopingLineSnd";
    case KPToolLoopingLine2: return @"LoopingLine2Snd";
    case KPToolBricks: return @"BricksSnd";
    case KPToolLog: return @"LogSnd";
    case KPToolWindow: return @"WindowSnd";
    case KPToolDoor: return @"DoorSnd";
    case KPToolDoorPlain: return @"DoorPlainSnd";
    case KPToolRoof: return @"RoofSnd";
    case KPToolColorTile: return @"ColorTileSnd";
    case KPToolMirror8: return @"8WayMirrorSnd";
    case KPToolSplat: return @"SplatSnd";
    case KPToolTree: return @"TreeSnd";
    case KPToolPoly: return @"PolySnd";
    case KPToolTriSpin: return @"TriSpinSnd";
    case KPToolWhispyCircle: return @"WhispyCircleSnd";
    case KPToolMadonna: return @"MadonaSnd";
    case KPToolDotToDot: return @"DotToDotSnd";
    case KPToolParticle: return @"ParticleSnd";
    case KPToolCircle: case KPToolCircleOutline: return @"CircleSnd";
    case KPToolCustomBrush: return custom >= 1 && custom <= 16 ? [NSString stringWithFormat:@"CustomBrush%dSnd", custom] : nil;
    default: return nil;
    }
}

- (id)initWithResourcesPath:(NSString *)path
{
    if ((self = [super init])) {
        _path = [path copy];
        _config = KPConfigCreateWithFile([[path stringByAppendingPathComponent:@"en.lproj/KPD3.cfg"] fileSystemRepresentation]);
        __block KPToolSound *me = self;
        _play = [^(uint16_t soundID, BOOL loop) { [me playDefault:soundID loop:loop]; } copy];
        _stopLoop = [^{ [me->_loopPlayer stop]; } copy];
    }
    return self;
}

- (void)dealloc
{
    [_loopPlayer stop];
    [_onePlayer stop];
    [_loopPlayer release];
    [_onePlayer release];
    if (_archive) MHKArchiveClose(_archive);
    if (_config) KPConfigFree(_config);
    [_path release];
    [_play release];
    [_stopLoop release];
    [super dealloc];
}

- (void (^)(uint16_t, BOOL))play { return _play; }
- (void)setPlay:(void (^)(uint16_t, BOOL))block { [_play release]; _play = [block copy]; }
- (void (^)(void))stopLoop { return _stopLoop; }
- (void)setStopLoop:(void (^)(void))block { [_stopLoop release]; _stopLoop = [block copy]; }
- (BOOL)active { return _active; }

- (void)playDefault:(uint16_t)soundID loop:(BOOL)loop
{
    if (!_archive) {
        NSString *file = [_path stringByAppendingPathComponent:@"en.lproj/Data/Tools/WackyBrushSounds.MHK"];
        _archive = MHKArchiveOpen([file fileSystemRepresentation]);
        if (!_archive) return;
    }
    KPSoundPlayer *player;
    if (loop) { if (!_loopPlayer) _loopPlayer = [[KPSoundPlayer alloc] init]; player = _loopPlayer; }
    else { if (!_onePlayer) _onePlayer = [[KPSoundPlayer alloc] init]; player = _onePlayer; }
    [player playSound:soundID fromArchive:_archive loop:loop];
}

- (BOOL)beginSection:(NSString *)section
{
    [self end];
    if (!_config || !section || !KPConfigHasSection(_config, [section UTF8String])) return NO;
    const char *s = [section UTF8String];
    _continuous = KPConfigGetBool(_config, s, "continuous", 0);
    _start = KPConfigGetInt(_config, s, "startSoundID", 0);
    _loop = KPConfigGetInt(_config, s, "loopSoundID", 0);
    _stop = KPConfigGetInt(_config, s, "stopSoundID", 0);
    _dir[0] = KPConfigGetInt(_config, s, "directionNorth", 0);
    _dir[1] = KPConfigGetInt(_config, s, "directionSouth", 0);
    _dir[2] = KPConfigGetInt(_config, s, "directionEast", 0);
    _dir[3] = KPConfigGetInt(_config, s, "directionWest", 0);
    _active = YES;
    _dx = _dy = 0;
    _lastDirection = -1;
    if (_start > 0 && _play) _play((uint16_t)_start, NO);
    if (_continuous && _loop > 0 && _play) _play((uint16_t)_loop, YES);
    return YES;
}

- (void)moveByX:(double)dx y:(double)dy
{
    if (!_active || _continuous) return;
    _dx += dx; _dy += dy;
    if (hypot(_dx, _dy) < kDirectionDistance) return;
    int direction = fabs(_dx) > fabs(_dy) ? (_dx > 0 ? 2 : 3) : (_dy > 0 ? 1 : 0);   // y runs down: positive is south
    _dx = _dy = 0;
    if (direction == _lastDirection) return;                                         // the same way on: it is already sounding
    _lastDirection = direction;
    int sound = _dir[direction] > 0 ? _dir[direction] : _loop;
    if (sound > 0 && _play) _play((uint16_t)sound, NO);
}

- (void)end
{
    if (!_active) return;
    _active = NO;
    if (_stopLoop) _stopLoop();
    if (_stop > 0 && _play) _play((uint16_t)_stop, NO);
}

@end
