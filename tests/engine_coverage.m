// Presses every tool with real mouse events under KP3D_ENGINE=1 and KP3D_ENGINE_TRACE=1 and prints which ones reach the engine path
// ("tool N: engine lines M"; M is the number of trace lines the tool's press, drags, release and timer ticks produced). Not a pass/fail
// test: `tools/engine_coverage.py` turns the output into the table in docs/coverage.md. Run it as
//   KP3D_ENGINE=1 KP3D_ENGINE_TRACE=1 KP3D_RESOURCES=<original Resources> build/engine_coverage
#import "../src/App/KPCanvasView.h"
int main(void)
{
    @autoreleasepool {
        [NSApplication sharedApplication];
        KPCanvasView *v = [[KPCanvasView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200) size:NSMakeSize(600, 400)];
        v.color = [NSColor redColor]; v.brushSize = 8;
        NSPoint pts[4] = {{60, 60}, {100, 90}, {140, 80}, {180, 120}};
        int order[KPToolDrippy + 1], n = 0;
        order[n++] = KPToolCutFree;   // before the other cut tools: a lifted piece waits for the click that puts it down
        for (int t = 0; t <= KPToolDrippy; t++) if (t != KPToolCutFree) order[n++] = t;
        for (int k = 0; k < n; k++) {
            int t = order[k];
            [v clear];
            v.tool = (KPTool)t;
            fflush(stderr);
            char path[64];
            snprintf(path, sizeof path, "/tmp/kp_cov_%d.txt", getpid());
            int saved = dup(2);
            FILE *f = freopen(path, "w", stderr);
            (void)f;
            NSEventType types[4] = {NSEventTypeLeftMouseDown, NSEventTypeLeftMouseDragged, NSEventTypeLeftMouseDragged, NSEventTypeLeftMouseUp};
            for (int i = 0; i < 4; i++) {
                NSEvent *e = [NSEvent mouseEventWithType:types[i] location:[v convertPoint:pts[i] toView:nil] modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:i clickCount:1 pressure:i < 3];
                if (i == 0) [v mouseDown:e]; else if (i == 3) [v mouseUp:e]; else [v mouseDragged:e];
            }
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
            [v mouseUp:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:[v convertPoint:pts[3] toView:nil] modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:9 clickCount:1 pressure:0]];
            fflush(stderr);
            dup2(saved, 2); close(saved);
            int lines = 0;
            FILE *r = fopen(path, "r");
            char buf[256];
            while (r && fgets(buf, sizeof buf, r)) if (!strncmp(buf, "engine:", 7)) lines++;
            if (r) fclose(r);
            unlink(path);
            printf("tool %d: engine lines %d\n", t, lines);
        }
    }
    return 0;
}
