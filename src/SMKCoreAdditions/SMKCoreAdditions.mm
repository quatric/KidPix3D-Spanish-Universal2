#include "SMKCoreAdditions.h"
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <mach/mach_time.h>
#include <mach/mach.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#import <Foundation/Foundation.h>

void LogError(const char *fmt, ...)
{
    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    fputc('\n', stderr);
    va_end(args);
}

void LogWarning(const char *fmt, ...)
{
    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    fputc('\n', stderr);
    va_end(args);
}

void CADebuggerStop()
{
}

const char *CAException::what() const throw()
{
    return "CAException";
}

double CAHostTimeBase::sFrequency = 0;
uint32_t CAHostTimeBase::sToNanosNumerator = 0;
uint32_t CAHostTimeBase::sToNanosDenominator = 0;
uint32_t CAHostTimeBase::sFromNanosNumerator = 0;
uint32_t CAHostTimeBase::sFromNanosDenominator = 0;
bool CAHostTimeBase::sIsInited = false;
bool CAHostTimeBase::sUseMicroseconds = false;
uint32_t CAHostTimeBase::sMinDelta = 0;

void CAHostTimeBase::Initialize()
{
    mach_timebase_info_data_t info;
    mach_timebase_info(&info);
    sMinDelta = 1;
    sIsInited = true;
    sToNanosNumerator = info.numer;
    sToNanosDenominator = info.denom;
    sFromNanosNumerator = info.denom;
    sFromNanosDenominator = info.numer;
    sFrequency = ((double)info.denom / (double)info.numer) * 1000000000.0;
}

uint64_t CAHostTimeBase::GetCurrentTime()
{
    return mach_absolute_time();
}

uint64_t CAHostTimeBase::ConvertToNanos(uint64_t host)
{
    if (!sIsInited)
        Initialize();
    return (uint64_t)((double)host * sToNanosNumerator / sToNanosDenominator);
}

uint64_t CAHostTimeBase::ConvertFromNanos(uint64_t nanos)
{
    if (!sIsInited)
        Initialize();
    return (uint64_t)((double)nanos * sFromNanosNumerator / sFromNanosDenominator);
}

CAMutex::CAMutex(const char *name) : mName(name), mOwner(0)
{
    pthread_mutex_init(&mMutex, NULL);
}

CAMutex::~CAMutex()
{
    pthread_mutex_destroy(&mMutex);
}

// A thread that already holds the mutex does not lock it again; the return
// value says whether the caller took the lock and so must unlock.
bool CAMutex::Lock()
{
    if (pthread_equal(pthread_self(), mOwner) && mOwner)
        return false;
    pthread_mutex_lock(&mMutex);
    mOwner = pthread_self();
    return true;
}

void CAMutex::Unlock()
{
    mOwner = 0;
    pthread_mutex_unlock(&mMutex);
}

bool CAMutex::Try(bool &outWasLocked)
{
    if (pthread_equal(pthread_self(), mOwner) && mOwner) {
        outWasLocked = false;
        return true;
    }
    if (pthread_mutex_trylock(&mMutex) == 0) {
        mOwner = pthread_self();
        outWasLocked = true;
        return true;
    }
    outWasLocked = false;
    return false;
}

CAGuard::CAGuard(const char *name) : CAMutex(name)
{
    pthread_cond_init(&mCondVar, NULL);
}

CAGuard::~CAGuard()
{
    pthread_cond_destroy(&mCondVar);
}

void CAGuard::Wait()
{
    pthread_t owner = mOwner;
    mOwner = 0;
    pthread_cond_wait(&mCondVar, &mMutex);
    mOwner = owner;
}

bool CAGuard::WaitFor(uint64_t nanos)
{
    struct timespec ts;
    uint64_t total = nanos;
    struct timespec now;
    clock_gettime(CLOCK_REALTIME, &now);
    total += (uint64_t)now.tv_sec * 1000000000ull + now.tv_nsec;
    ts.tv_sec = (time_t)(total / 1000000000ull);
    ts.tv_nsec = (long)(total % 1000000000ull);
    pthread_t owner = mOwner;
    mOwner = 0;
    int result = pthread_cond_timedwait(&mCondVar, &mMutex, &ts);
    mOwner = owner;
    return result == ETIMEDOUT;
}

bool CAGuard::WaitUntil(uint64_t hostTime)
{
    uint64_t now = CAHostTimeBase::GetCurrentTime();
    if (hostTime <= now)
        return true;
    return WaitFor(CAHostTimeBase::ConvertToNanos(hostTime - now));
}

void CAGuard::Notify()
{
    pthread_cond_signal(&mCondVar);
}

void CAGuard::NotifyAll()
{
    pthread_cond_broadcast(&mCondVar);
}

void CAConditionGuard::LockWhenCondition(uint32_t cond)
{
    Lock();
    while (mCondition != cond)
        Wait();
}

bool CAConditionGuard::LockWhenConditionFor(uint32_t cond, uint64_t nanos, bool &outLocked)
{
    outLocked = false;
    uint64_t deadline = CAHostTimeBase::GetCurrentTime() + CAHostTimeBase::ConvertFromNanos(nanos);
    return LockWhenConditionBefore(cond, deadline, outLocked);
}

bool CAConditionGuard::LockWhenConditionBefore(uint32_t cond, uint64_t hostTime, bool &outLocked)
{
    outLocked = Lock();
    while (mCondition != cond) {
        if (WaitUntil(hostTime))
            return mCondition == cond;
    }
    return true;
}

bool CAConditionGuard::TryLockWhenCondition(uint32_t cond, bool &outLocked)
{
    bool locked;
    if (!Try(locked)) {
        outLocked = false;
        return false;
    }
    outLocked = locked;
    if (mCondition == cond)
        return true;
    if (locked)
        Unlock();
    outLocked = false;
    return false;
}

void CAConditionGuard::UnlockWithCondition(uint32_t cond)
{
    mCondition = cond;
    NotifyAll();
    Unlock();
}

CAPThread::CAPThread(ThreadRoutine routine, void *param, uint32_t priority, bool fixedPriority)
    : mPThread(0), mSpawningThreadPriority(getScheduledPriority(pthread_self(), 1)), mThreadRoutine(routine), mThreadParameter(param),
      mPriority(priority), mPeriod(0), mComputation(0), mConstraint(0), mIsPreemptible(true), mFixedPriority(fixedPriority), mTimeConstraintSet(false)
{
}

CAPThread::CAPThread(ThreadRoutine routine, void *param, uint32_t period, uint32_t computation, uint32_t constraint, bool isPreemptible)
    : mPThread(0), mSpawningThreadPriority(getScheduledPriority(pthread_self(), 1)), mThreadRoutine(routine), mThreadParameter(param),
      mPriority(0), mPeriod(period), mComputation(computation), mConstraint(constraint), mIsPreemptible(isPreemptible), mFixedPriority(false), mTimeConstraintSet(true)
{
}

CAPThread::~CAPThread()
{
}

void CAPThread::Start()
{
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    pthread_create(&mPThread, &attr, (ThreadRoutine)Entry, this);
    pthread_attr_destroy(&attr);
}

void *CAPThread::Entry(CAPThread *thread)
{
    if (thread->mTimeConstraintSet)
        thread->SetTimeConstraints(thread->mPeriod, thread->mComputation, thread->mConstraint, thread->mIsPreemptible);
    else if (thread->mPriority)
        thread->SetPriority(thread->mPriority, thread->mFixedPriority);
    void *result = thread->mThreadRoutine(thread->mThreadParameter);
    return result;
}

uint32_t CAPThread::GetScheduledPriority()
{
    return getScheduledPriority(mPThread ? mPThread : pthread_self(), 1);
}

uint32_t CAPThread::getScheduledPriority(pthread_t thread, int)
{
    struct sched_param param;
    int policy;
    if (pthread_getschedparam(thread, &policy, &param) != 0)
        return 0;
    return (uint32_t)param.sched_priority;
}

void CAPThread::SetPriority(uint32_t priority, bool)
{
    struct sched_param param;
    int policy;
    pthread_t thread = mPThread ? mPThread : pthread_self();
    if (pthread_getschedparam(thread, &policy, &param) == 0) {
        param.sched_priority = (int)priority;
        pthread_setschedparam(thread, policy, &param);
    }
}

void CAPThread::SetTimeConstraints(uint32_t period, uint32_t computation, uint32_t constraint, bool preemptible)
{
    thread_time_constraint_policy_data_t policy;
    policy.period = period;
    policy.computation = computation;
    policy.constraint = constraint;
    policy.preemptible = preemptible;
    thread_policy_set(pthread_mach_thread_np(mPThread ? mPThread : pthread_self()), THREAD_TIME_CONSTRAINT_POLICY,
                      (thread_policy_t)&policy, THREAD_TIME_CONSTRAINT_POLICY_COUNT);
}

CAAutoreleasePool::CAAutoreleasePool() : mPool([[NSAutoreleasePool alloc] init])
{
}

CAAutoreleasePool::~CAAutoreleasePool()
{
    [(NSAutoreleasePool *)mPool release];
}

double CAAutoDeletePool::sFireInterval = 5.0;
const double CAAutoRemovableObject::kDefaultDeleteInterval = 60.0;

CAAutoDeletePool::CAAutoDeletePool() : mTimer(NULL), mHasTimer(false), mMutex("CAAutoDeletePool")
{
}

CAAutoDeletePool *CAAutoDeletePool::GetSharedInstance()
{
    static CAAutoDeletePool *instance = NULL;
    if (!instance) {
        instance = new CAAutoDeletePool();
        instance->Init();
    }
    return instance;
}

void CAAutoDeletePool::Init()
{
    CFRunLoopTimerContext context = {0, this, NULL, NULL, NULL};
    CFRunLoopTimerRef timer = CFRunLoopTimerCreate(kCFAllocatorDefault, CFAbsoluteTimeGetCurrent() + sFireInterval, sFireInterval, 0, 0, TimerCallback, &context);
    CFRunLoopRef loop = CFRunLoopGetCurrent();
    if (timer)
        CFRunLoopAddTimer(loop, timer, kCFRunLoopCommonModes);
    if (mHasTimer && mTimer) {
        CFRelease(mTimer);
        mTimer = NULL;
    }
    mTimer = timer;
    mHasTimer = true;
}

void CAAutoDeletePool::Uninit()
{
    if (mTimer) {
        CFRunLoopTimerInvalidate(mTimer);
        CFRelease(mTimer);
        mTimer = NULL;
    }
    mHasTimer = false;
}

void CAAutoDeletePool::Reinit()
{
    Uninit();
    Init();
}

void CAAutoDeletePool::Print()
{
    printf("CAAutoDeletePool: %lu objects\n", (unsigned long)mObjects.size());
}

void CAAutoDeletePool::Add(CAAutoRemovableObject *o)
{
    CAMutex::Locker lock(mMutex);
    mObjects.insert(o);
}

void CAAutoDeletePool::Remove(CAAutoRemovableObject *o)
{
    CAMutex::Locker lock(mMutex);
    mObjects.erase(o);
}

void CAAutoDeletePool::TimerCallback(CFRunLoopTimerRef, void *info)
{
    if (info)
        static_cast<CAAutoDeletePool *>(info)->RemoveObjects();
}

// Collects the expired objects under the lock, then removes them outside of it.
void CAAutoDeletePool::RemoveObjects()
{
    std::set<CAAutoRemovableObject *> expired;
    {
        CAMutex::Locker lock(mMutex);
        for (std::set<CAAutoRemovableObject *>::iterator i = mObjects.begin(); i != mObjects.end(); ++i)
            if ((*i)->IsExpired())
                expired.insert(*i);
    }
    for (std::set<CAAutoRemovableObject *>::iterator i = expired.begin(); i != expired.end(); ++i)
        if (*i)
            (*i)->Remove();
}

void CAAutoRemovableObject::Initialize(double deleteInterval)
{
    CAAutoDeletePool::sFireInterval = deleteInterval;
    CAAutoDeletePool::GetSharedInstance();
}

CAAutoRemovableObject::CAAutoRemovableObject() : mDeleteInterval(kDefaultDeleteInterval), mLastUse(CFAbsoluteTimeGetCurrent())
{
    CAAutoDeletePool::GetSharedInstance()->Add(this);
}

CAAutoRemovableObject::~CAAutoRemovableObject()
{
    CAAutoDeletePool::GetSharedInstance()->Remove(this);
}

bool CAAutoRemovableObject::IsExpired()
{
    return CFAbsoluteTimeGetCurrent() - mLastUse > mDeleteInterval;
}

void CAAutoRemovableObject::Remove()
{
    delete this;
}

void CAAutoRemovableObject::Touch()
{
    mLastUse = CFAbsoluteTimeGetCurrent();
}

uint32_t CACFString::GetStringByteLength(const CFStringRef s, CFStringEncoding encoding)
{
    CFIndex bytes = 0;
    if (s)
        CFStringGetBytes(s, CFRangeMake(0, CFStringGetLength(s)), encoding, 0, false, NULL, 0x7fffffff, &bytes);
    return (uint32_t)bytes;
}

void CACFString::GetCString(const CFStringRef s, char *buf, uint32_t &ioSize, CFStringEncoding encoding)
{
    CFIndex used = 0;
    if (s && ioSize) {
        CFIndex length = CFStringGetLength(s);
        CFStringGetBytes(s, CFRangeMake(0, length), encoding, 0, false, (UInt8 *)buf, ioSize - 1, &used);
    }
    if (ioSize)
        buf[used] = 0;
    ioSize = (uint32_t)used;
}

void CACFString::GetUnicodeString(const CFStringRef s, UniChar *buf, uint32_t &ioChars)
{
    CFIndex length = s ? CFStringGetLength(s) : 0;
    if ((uint32_t)length > ioChars)
        length = ioChars;
    if (s && length)
        CFStringGetCharacters(s, CFRangeMake(0, length), buf);
    ioChars = (uint32_t)length;
}

bool operator==(const CACFString &a, const CACFString &b)
{
    return CFStringCompare(a.GetCFString(), b.GetCFString(), 0) == kCFCompareEqualTo;
}

bool operator<(const CACFString &a, const CACFString &b)
{
    return CFStringCompare(a.GetCFString(), b.GetCFString(), 0) == kCFCompareLessThan;
}

int32_t CACFNumber::GetSInt32() const
{
    int32_t value = 0;
    if (mNumber)
        CFNumberGetValue(mNumber, kCFNumberSInt32Type, &value);
    return value;
}

// The raw 32 bits are read as sign and magnitude 16.16 fixed point.
float CACFNumber::GetFixed32() const
{
    int32_t raw = GetSInt32();
    float sign = raw < 0 ? -1.0f : 1.0f;
    int32_t magnitude = (int32_t)sign * raw;
    return sign * ((float)((magnitude & 0x7fff0000) >> 16) + (float)(magnitude & 0xffff) * 1.5258789e-05f);
}

CFDictionaryRef CACFDictionary::DictionaryNamed(CFStringRef name, CFStringRef extension)
{
    return DictionaryNamedInBundle(name, CFBundleGetMainBundle(), extension);
}

CFDictionaryRef CACFDictionary::DictionaryNamedInBundle(CFStringRef name, CFBundleRef bundle, CFStringRef extension)
{
    CFURLRef url = CFBundleCopyResourceURL(bundle, name, extension, NULL);
    if (!url)
        return NULL;
    CFDictionaryRef result = DictionaryWithContentsOfFile(url);
    CFRelease(url);
    return result;
}

CFDictionaryRef CACFDictionary::DictionaryWithContentsOfFile(CFURLRef url)
{
    CFDataRef data = NULL;
    if (!CFURLCreateDataAndPropertiesFromResource(kCFAllocatorDefault, url, &data, NULL, NULL, NULL) || !data)
        return NULL;
    CFPropertyListRef plist = CFPropertyListCreateWithData(kCFAllocatorDefault, data, kCFPropertyListImmutable, NULL, NULL);
    CFRelease(data);
    if (plist && CFGetTypeID(plist) != CFDictionaryGetTypeID()) {
        CFRelease(plist);
        plist = NULL;
    }
    return (CFDictionaryRef)plist;
}

CFDictionaryRef CACFDictionary::DictionaryWithObjectForKey(const void *object, const void *key)
{
    return CFDictionaryCreate(kCFAllocatorDefault, &key, &object, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
}

CACFMachPort::CACFMachPort(Callback cb, void *info) : mPort(NULL), mSource(NULL)
{
    CFMachPortContext context = {0, info, NULL, NULL, NULL};
    mPort = CFMachPortCreate(kCFAllocatorDefault, (CFMachPortCallBack)cb, &context, NULL);
    if (mPort) {
        mSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, mPort, 0);
        if (mSource)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), mSource, kCFRunLoopCommonModes);
    }
}

CACFMachPort::~CACFMachPort()
{
    if (mSource) {
        CFRunLoopRemoveSource(CFRunLoopGetCurrent(), mSource, kCFRunLoopCommonModes);
        CFRelease(mSource);
    }
    if (mPort) {
        CFMachPortInvalidate(mPort);
        CFRelease(mPort);
    }
}

CACFLocalMessagePort::CACFLocalMessagePort(CFStringRef name, Callback cb, Invalidation inval, void *info) : mPort(NULL), mSource(NULL)
{
    CFMessagePortContext context = {0, info, NULL, NULL, NULL};
    mPort = CFMessagePortCreateLocal(kCFAllocatorDefault, name, cb, &context, NULL);
    if (mPort) {
        if (inval)
            CFMessagePortSetInvalidationCallBack(mPort, inval);
        mSource = CFMessagePortCreateRunLoopSource(kCFAllocatorDefault, mPort, 0);
        if (mSource)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), mSource, kCFRunLoopCommonModes);
    }
}

CACFLocalMessagePort::~CACFLocalMessagePort()
{
    if (mSource) {
        CFRunLoopRemoveSource(CFRunLoopGetCurrent(), mSource, kCFRunLoopCommonModes);
        CFRelease(mSource);
    }
    if (mPort) {
        CFMessagePortInvalidate(mPort);
        CFRelease(mPort);
    }
}

CACFRemoteMessagePort::CACFRemoteMessagePort(CFStringRef name, Invalidation inval) : mPort(CFMessagePortCreateRemote(kCFAllocatorDefault, name))
{
    if (mPort && inval)
        CFMessagePortSetInvalidationCallBack(mPort, inval);
}

CACFRemoteMessagePort::~CACFRemoteMessagePort()
{
    if (mPort) {
        CFMessagePortInvalidate(mPort);
        CFRelease(mPort);
    }
}

CACFRunLoopTimer::CACFRunLoopTimer(double interval, double firstFire) : mTimer(NULL)
{
    CFRunLoopTimerContext context = {0, this, NULL, NULL, NULL};
    mTimer = CFRunLoopTimerCreate(kCFAllocatorDefault, firstFire, interval, 0, 0, (CFRunLoopTimerCallBack)TimerCallBack, &context);
    if (mTimer)
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), mTimer, kCFRunLoopCommonModes);
}

CACFRunLoopTimer::~CACFRunLoopTimer()
{
    Cancel();
    if (mTimer)
        CFRelease(mTimer);
}

void CACFRunLoopTimer::FireAt(double absoluteTime)
{
    CFRunLoopTimerSetNextFireDate(mTimer, absoluteTime);
}

void CACFRunLoopTimer::TimerCallBack(CFRunLoopTimerRef, CACFRunLoopTimer *self)
{
    self->Fire();
}

void CACFRunLoopTimer::Cancel()
{
    if (mTimer) {
        CFRunLoopRemoveTimer(CFRunLoopGetCurrent(), mTimer, kCFRunLoopCommonModes);
        CFRunLoopTimerInvalidate(mTimer);
    }
}

CAFileManager *CAFileManager::GetDefaultManager()
{
    static CAFileManager *manager = new CAFileManager();
    return manager;
}

CAFileManager::CAFileManager()
{
}

CAFileManager::~CAFileManager()
{
}

char *CAFileManager::CreateFileSystemRepresentation(CFURLRef url)
{
    char *buffer = (char *)malloc(PATH_MAX);
    if (!buffer)
        return NULL;
    if (!CFURLGetFileSystemRepresentation(url, true, (UInt8 *)buffer, PATH_MAX)) {
        free(buffer);
        return NULL;
    }
    return buffer;
}

CFStringRef CAFileManager::CopyFileSystemPath(CFURLRef url)
{
    return CFURLCopyFileSystemPath(url, kCFURLPOSIXPathStyle);
}

bool CAFileManager::FileExistsAtURL(CFURLRef url)
{
    bool isDirectory;
    return FileExistsAtURL(url, isDirectory);
}

bool CAFileManager::FileExistsAtURL(CFURLRef url, bool &outIsDirectory)
{
    outIsDirectory = false;
    char *path = CreateFileSystemRepresentation(url);
    if (!path)
        return false;
    struct stat st;
    bool exists = stat(path, &st) == 0;
    if (exists)
        outIsDirectory = S_ISDIR(st.st_mode);
    free(path);
    return exists;
}

bool CAFileManager::CreateFileAtURL(CFURLRef url)
{
    char *path = CreateFileSystemRepresentation(url);
    if (!path)
        return false;
    int fd = open(path, O_CREAT | O_EXCL | O_WRONLY, 0644);
    free(path);
    if (fd < 0)
        return false;
    close(fd);
    return true;
}

bool CAFileManager::CreateFileAtPath(CFStringRef path)
{
    CFURLRef url = CFURLCreateWithFileSystemPath(kCFAllocatorDefault, path, kCFURLPOSIXPathStyle, false);
    if (!url)
        return false;
    bool result = CreateFileAtURL(url);
    CFRelease(url);
    return result;
}

bool CAFileManager::RemoveFileAtURL(CFURLRef url)
{
    char *path = CreateFileSystemRepresentation(url);
    if (!path)
        return false;
    bool result = unlink(path) == 0;
    free(path);
    return result;
}

bool CAFileManager::RemoveFileAtPath(CFStringRef path)
{
    CFURLRef url = CFURLCreateWithFileSystemPath(kCFAllocatorDefault, path, kCFURLPOSIXPathStyle, false);
    if (!url)
        return false;
    bool result = RemoveFileAtURL(url);
    CFRelease(url);
    return result;
}

uint64_t CAFileManager::GetFileSize(CFURLRef url)
{
    char *path = CreateFileSystemRepresentation(url);
    if (!path)
        return 0;
    struct stat st;
    uint64_t size = stat(path, &st) == 0 ? (uint64_t)st.st_size : 0;
    free(path);
    return size;
}

int32_t CAFileManager::URLToFSRef(CFURLRef url, FSRef &outRef, bool &outIsDirectory)
{
    outIsDirectory = false;
    if (!CFURLGetFSRef(url, &outRef))
        return -43;
    return 0;
}


CAUserDefaults::CAUserDefaults()
{
}

CAUserDefaults *CAUserDefaults::GetStandardUserDefaults()
{
    static CAUserDefaults *defaults = new CAUserDefaults();
    return defaults;
}

void CAUserDefaults::RegisterDefaults(CFDictionaryRef defaults)
{
    [[NSUserDefaults standardUserDefaults] registerDefaults:(NSDictionary *)defaults];
}

CFTypeRef CAUserDefaults::GetObjectForKey(CFStringRef key)
{
    return [[NSUserDefaults standardUserDefaults] objectForKey:(NSString *)key];
}

void CAUserDefaults::SetObjectForKey(const void *value, CFStringRef key)
{
    [[NSUserDefaults standardUserDefaults] setObject:(id)value forKey:(NSString *)key];
}

void CAUserDefaults::Synchronize()
{
    [[NSUserDefaults standardUserDefaults] synchronize];
}

CFDictionaryRef CAUserDefaults::GetDictionaryRepresentation()
{
    return (CFDictionaryRef)[[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
}

void CAUserDefaults::ReloadDictionaryRepresentation()
{
    Synchronize();
}

CFStringRef CANotificationCenter::EveryName = CFSTR("");
const void *CANotificationCenter::EveryObject = NULL;

bool operator<(const CANotification &a, const CANotification &b)
{
    CFComparisonResult r = CFStringCompare(a.mName, b.mName, 0);
    if (r != kCFCompareEqualTo)
        return r == kCFCompareLessThan;
    return a.mObject < b.mObject;
}

bool CANotificationCenter::Observer::operator<(const Observer &o) const
{
    if (mObserver != o.mObserver)
        return mObserver < o.mObserver;
    return (void *)mCallback < (void *)o.mCallback;
}

CANotificationCenter::CANotificationCenter() : mMutex("CANotificationCenter")
{
}

CANotificationCenter *CANotificationCenter::GetDefaultCenter()
{
    static CANotificationCenter *center = new CANotificationCenter();
    return center;
}

void CANotificationCenter::AddObserver(void *observer, Callback cb, CFStringRef name, const void *object)
{
    CAMutex::Locker lock(mMutex);
    Observer entry = {observer, cb};
    mMap[CANotification(name ? name : EveryName, object)].insert(entry);
}

void CANotificationCenter::RemoveObserver(void *observer, CFStringRef name, const void *object)
{
    CAMutex::Locker lock(mMutex);
    bool anyName = !name || CFStringCompare(name, EveryName, 0) == kCFCompareEqualTo;
    for (Map::iterator m = mMap.begin(); m != mMap.end();) {
        bool match = (anyName || CFStringCompare(m->first.mName, name, 0) == kCFCompareEqualTo)
                     && (!object || m->first.mObject == object);
        if (match) {
            for (std::set<Observer>::iterator o = m->second.begin(); o != m->second.end();) {
                if (o->mObserver == observer)
                    m->second.erase(o++);
                else
                    ++o;
            }
        }
        if (m->second.empty())
            mMap.erase(m++);
        else
            ++m;
    }
}

// Sends the notification to the observers of its exact name and object and
// of the wildcard combinations. The observers are copied first so a callback
// can add or remove observers.
void CANotificationCenter::PostNotification(const CANotification &n)
{
    std::set<Observer> targets;
    {
        CAMutex::Locker lock(mMutex);
        const CFStringRef names[2] = {n.mName, EveryName};
        const void *objects[2] = {n.mObject, EveryObject};
        for (int i = 0; i < 2; i++)
            for (int j = 0; j < 2; j++) {
                Map::iterator m = mMap.find(CANotification(names[i], objects[j]));
                if (m != mMap.end())
                    targets.insert(m->second.begin(), m->second.end());
            }
    }
    for (std::set<Observer>::iterator o = targets.begin(); o != targets.end(); ++o)
        o->mCallback(o->mObserver, n);
}

void *CASharedLibrary::LoadLibraryAndGetRoutineAddress(const char *routine, const char *library, const char *path)
{
    char full[PATH_MAX];
    snprintf(full, sizeof(full), "%s/%s", path ? path : "", library);
    void *handle = dlopen(full, RTLD_LAZY);
    if (!handle)
        handle = dlopen(library, RTLD_LAZY);
    return handle ? dlsym(handle, routine) : NULL;
}

void *CASharedLibrary::GetRoutineAddressIfLibraryLoaded(const char *routine, const char *library, const char *path)
{
    char full[PATH_MAX];
    snprintf(full, sizeof(full), "%s/%s", path ? path : "", library);
    void *handle = dlopen(full, RTLD_LAZY | RTLD_NOLOAD);
    if (!handle)
        handle = dlopen(library, RTLD_LAZY | RTLD_NOLOAD);
    return handle ? dlsym(handle, routine) : NULL;
}
