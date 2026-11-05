// Dumps a Mill installer's Archive.zplist as JSON: every object (key), its properties and its file list
// (entry path, type, size, permissions, symlink target, forks and their segments in Archive.zp), and the tasks.
#import <Foundation/Foundation.h>
#include <zlib.h>
static id plain(id o){
 if([o isKindOfClass:[NSDictionary class]]){NSMutableDictionary*m=[NSMutableDictionary dictionary];for(id k in o)m[[k description]]=plain(o[k]);return m;}
 if([o isKindOfClass:[NSArray class]]){NSMutableArray*a=[NSMutableArray array];for(id x in o)[a addObject:plain(x)];return a;}
 if([o isKindOfClass:[NSNumber class]]||[o isKindOfClass:[NSString class]])return o;
 if([o isKindOfClass:[NSData class]])return [o base64EncodedStringWithOptions:0];
 return [o description];
}
int main(int argc,char**argv){@autoreleasepool{
 NSData *z=[NSData dataWithContentsOfFile:@(argv[1])];
 uLongf n=64<<20; NSMutableData *d=[NSMutableData dataWithLength:n];
 if(uncompress(d.mutableBytes,&n,z.bytes,z.length)!=Z_OK){fputs("zfail\n",stderr);return 1;} d.length=n;
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
 id o=[NSUnarchiver unarchiveObjectWithData:d];
 NSData *j=[NSJSONSerialization dataWithJSONObject:plain(o) options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:nil];
 fwrite(j.bytes,1,j.length,stdout);
}}
