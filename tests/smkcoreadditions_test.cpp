#include "../src/SMKCoreAdditions/SMKCoreAdditions.h"
#include <stdio.h>
#include <unistd.h>
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
static int got;
static void note(void *o, const CANotification &n) { got += *(int *)o; }
static void *worker(void *p) { *(int *)p = 42; return 0; }
int main()
{
    CAHostTimeBase::Initialize();
    CHECK(CAHostTimeBase::ConvertToNanos(CAHostTimeBase::ConvertFromNanos(1000000)) > 990000);
    CAMutex m("t");
    { CAMutex::Locker l(m); bool locked; CHECK(m.Try(locked) && !locked); }
    CAConditionGuard g("g", 0);
    bool l;
    CHECK(!g.LockWhenConditionFor(1, 10000000, l));
    if (l) g.Unlock();
    int result = 0;
    CAPThread t(worker, &result, 0, false);
    t.Start();
    for (int i = 0; i < 100 && !result; i++) usleep(10000);
    CHECK(result == 42);
    int a = 1, b = 10;
    CANotificationCenter *c = CANotificationCenter::GetDefaultCenter();
    CFStringRef name = CFSTR("hi");
    c->AddObserver(&a, note, name, NULL);
    c->AddObserver(&b, note, CANotificationCenter::EveryName, NULL);
    c->PostNotification(CANotification(name, NULL));
    CHECK(got == 11);
    c->RemoveObserver(&a, name, NULL);
    c->PostNotification(CANotification(name, NULL));
    CHECK(got == 21);
    CFStringRef s = CFSTR("hello");
    CHECK(CACFString::GetStringByteLength(s, kCFStringEncodingUTF8) == 5);
    char buf[16]; uint32_t n = sizeof(buf);
    CACFString::GetCString(s, buf, n, kCFStringEncodingUTF8);
    CHECK(n == 5 && !strcmp(buf, "hello"));
    int32_t raw = 0x00018000;
    CFNumberRef num = CFNumberCreate(NULL, kCFNumberSInt32Type, &raw);
    CHECK(CACFNumber(num).GetFixed32() == 1.5f);
    CAFileManager *fm = CAFileManager::GetDefaultManager();
    CFURLRef u = CFURLCreateWithFileSystemPath(NULL, CFSTR("/tmp/kp3d_ca_test"), kCFURLPOSIXPathStyle, false);
    fm->RemoveFileAtURL(u);
    CHECK(fm->CreateFileAtURL(u) && fm->FileExistsAtURL(u) && fm->GetFileSize(u) == 0);
    CHECK(fm->RemoveFileAtURL(u) && !fm->FileExistsAtURL(u));
    printf(fails ? "%d failures\n" : "all passed\n", fails);
    return fails;
}
