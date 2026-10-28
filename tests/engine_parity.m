#import <Cocoa/Cocoa.h>
// The shell canvas and the reconstructed engine path (KPEnginePage) draw the same horizontal stroke with the real-brush sections of the
// original and are compared: the painted area must match (sections without spatter) and the alpha stay close. Needs KP3D_RESOURCES.
#import "../src/App/KPCanvasView.h"
#include "../src/Engine/KPEnginePage.h"
#include "../src/Effects/KPPads.h"
#include "../src/Effects/KPConfig.h"
static double zero(void){return 0;}
static int fails;
int main(void){ @autoreleasepool { [NSApplication sharedApplication];
 const char*root=getenv("KP3D_RESOURCES"); if(!root){puts("skipped (no KP3D_RESOURCES)");return 0;} NSString*res=[NSString stringWithUTF8String:root];
 const char* sections[]={"Marker","Crayon","Chalk","BristleBrush"}; KPTool tools[]={KPToolMarker,KPToolCrayon,KPToolChalk,KPToolBristle};
 for(int k=0;k<4;k++){
 KPCanvasView*v=[[KPCanvasView alloc] initWithFrame:NSMakeRect(0,0,200,100) size:NSMakeSize(400,200)];
 v.tool=tools[k]; v.brushSize=20; v.color=[NSColor colorWithDeviceRed:.8 green:0 blue:0 alpha:1];
 [v strokeFrom:NSMakePoint(20,50) to:NSMakePoint(170,50)];
 // engine
 NSString*cfg=[res stringByAppendingPathComponent:@"en.lproj/KPD3.cfg"];
 KPConfig*c=KPConfigCreateWithFile([cfg fileSystemRepresentation]); KPRealBrushSettings s; KPRealBrushSettingsFromConfig(c,sections[k],&s);
 KPPadsOpen([[res stringByAppendingPathComponent:@"Data/Tools/Brushes.MHK"] fileSystemRepresentation]); KPPad pad; KPPadForBrush(s.brushID,KPPadSizeIndex(20*1.0),&pad);
 static uint8_t img[200*400*4]; memset(img,0,sizeof img);
 KPEnginePage page; KPEnginePageInit(&page,img,400,200,400*4); uint8_t rgb[3]={204,0,0};
 KPEnginePageSetRealBrush(&page,pad.coverage,pad.width,pad.height,&s,rgb,zero);
 KPEnginePageMouseDown(&page,40,100); KPEnginePageMouseDragged(&page,340,100); KPEnginePageMouseUp(&page,340,100);
 long diff=0,cnt=0,ecnt=0; for(int x=0;x<400;x++)for(int y=0;y<200;y++){ NSColor*pc=[v paintColorAtPoint:NSMakePoint(x/2.0+0.25,y/2.0+0.25)]; int ca=(int)lround([pc alphaComponent]*255); int ea=img[(y*400+x)*4+3]; if(ca>0)cnt++; if(ea>0)ecnt++; diff+=abs(ca-ea);}
 if(s.spatter==0){ if(cnt!=ecnt){printf("FAIL %s painted area differs\n",sections[k]);fails++;} if(diff/(double)(cnt>0?cnt:1)>30){printf("FAIL %s alpha differs\n",sections[k]);fails++;} }
 printf("%s spacing %d pad %dx%d: canvas painted %ld engine painted %ld sum|alpha diff| %ld\n",sections[k],s.spacing,pad.width,pad.height,cnt,ecnt,diff);
 }}printf(fails?"%d failures\n":"all passed\n",fails);return fails!=0;}
