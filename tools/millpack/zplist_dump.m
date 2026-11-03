#import <Foundation/Foundation.h>
#include <zlib.h>
int main(int argc,char**argv){@autoreleasepool{
 NSData *z=[NSData dataWithContentsOfFile:@(argv[1])];
 uLongf n=16<<20; NSMutableData *d=[NSMutableData dataWithLength:n];
 if(uncompress(d.mutableBytes,&n,z.bytes,z.length)!=Z_OK){puts("zfail");return 1;} d.length=n;
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
 id o=[NSUnarchiver unarchiveObjectWithData:d];
 NSDictionary *props=o[@"YAAllObjectsPropertiesKey"];
 for(NSString *k in props){ for(NSDictionary *f in props[k][@"FilesList"]){
   printf("%s entry=%s size=%s\n",k.UTF8String,[[f[@"EntryPath"] description] UTF8String],[[f[@"Attributes"][@"NSFileSize"] description] UTF8String]);
   for(NSDictionary *fk in f[@"Forks"]){ printf(" fork %s\n",[[fk[@"ForkName"] description] UTF8String]);
     for(NSDictionary *s in fk[@"Segments"]) printf("  %s %s\n",[[s[@"OffsLO"] description] UTF8String],[[s[@"Length"] description] UTF8String]); }}}
 NSArray *tasks=o[@"YAAllTasksRepresentationsKey"]; if(![tasks isKindOfClass:[NSArray class]]) tasks=[(NSDictionary*)tasks allValues];
 for(id t in tasks) printf("TASK %s\n",[[t description] UTF8String]);
}}
