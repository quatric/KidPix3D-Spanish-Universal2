#import <Foundation/Foundation.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "../src/QuickDraw/QDNav.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
static char answer[1100];
static int asked, askedPut;
static QDNavOptions lastOptions;
static int chooser(int put, const QDNavOptions *o, char *path, size_t size)
{
    asked++; askedPut = put; lastOptions = *o;
    if (!answer[0]) return 0;
    strncpy(path, answer, size - 1);
    return 1;
}
int main(void)
{
    @autoreleasepool {
        const char *tmp = getenv("TMPDIR");
        char dir[1024];
        snprintf(dir, sizeof dir, "%s/qdnavXXXXXX", tmp && *tmp ? tmp : "/tmp");
        if (!mkdtemp(dir)) return 1;
        QDNavOptions o; QDNavDefaultOptions(&o);
        CHECK(o.title[0] == 0 && o.fileExtensionCount == 0 && o.defaultName[0] == 0);
        strcpy(o.title, "Open a picture"); strcpy(o.fileExtensions[0], "png"); strcpy(o.fileExtensions[1], "klb"); o.fileExtensionCount = 2;
        QDNavSetChooser(chooser);
        QDFSSpec spec;
        CHECK(QDNavGetFile(&o, &spec) == QDNavUserCanceled && asked == 1 && askedPut == 0 && strcmp(lastOptions.title, "Open a picture") == 0 && lastOptions.fileExtensionCount == 2);
        // an open dialog answers with an existing file as a spec
        char file[1100]; snprintf(file, sizeof file, "%s/picture.png", dir);
        FILE *f = fopen(file, "wb"); fputs("x", f); fclose(f);
        strcpy(answer, file);
        CHECK(QDNavGetFile(&o, &spec) == QDNavNoErr && strcmp(spec.name, "picture.png") == 0);
        char path[1536]; CHECK(QDFSSpecPath(&spec, path, sizeof path) == QDFileNoErr && strstr(path, "/picture.png") != NULL);
        int16_t ref; CHECK(QDFSpOpenDF(&spec, QDFsRdPerm, &ref) == QDFileNoErr); QDFSClose(ref);   // the spec is usable
        // the user picks a file that is not there: fnfErr
        snprintf(answer, sizeof answer, "%s/missing.png", dir);
        CHECK(QDNavGetFile(&o, &spec) == QDFileFNFErr);
        // a save dialog may name a new file, or an existing one
        QDNavOptions s; QDNavDefaultOptions(&s); strcpy(s.defaultName, "Untitled.png");
        snprintf(answer, sizeof answer, "%s/new.png", dir);
        CHECK(QDNavPutFile(&s, &spec) == QDNavNoErr && askedPut == 1 && strcmp(lastOptions.defaultName, "Untitled.png") == 0 && strcmp(spec.name, "new.png") == 0);
        CHECK(QDFSpCreate(&spec, 0, 0) == QDFileNoErr);                       // and the spec creates it
        strcpy(answer, file); CHECK(QDNavPutFile(&s, &spec) == QDNavNoErr && strcmp(spec.name, "picture.png") == 0);
        answer[0] = 0; CHECK(QDNavPutFile(&s, &spec) == QDNavUserCanceled);
        // a folder that does not exist
        strcpy(answer, "/nonexistent/folder/a.png"); CHECK(QDNavPutFile(&s, &spec) == QDNavParamErr);
        CHECK(QDNavGetFile(NULL, &spec) == QDNavParamErr && QDNavPutFile(&s, NULL) == QDNavParamErr);
        QDNavSetChooser(NULL);
        snprintf(path, sizeof path, "%s/new.png", dir); unlink(path); unlink(file); rmdir(dir);
        if (!fails) printf("qdnav_test: ok\n");
    }
    return fails;
}
