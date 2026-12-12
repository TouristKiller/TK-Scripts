// TK_GetCpuLoad: how busy REAPER is, without the Performance Meter window.
//
//  cpu       processor time of the whole REAPER process, 100 = all cores fully used;
//            over the last two seconds: the system counts processor time in coarse steps,
//            and this comes closest to REAPER's own number
//  realtime  time REAPER needs for an audio block / the length of that block, averaged;
//            near 100 the sound starts to break up
//  peak      the worst single block of the same period
//
// The audio hook is only registered once a script asks for the load, so people who do not
// use it pay nothing. In the audio thread there are only two clock reads and a few atomics.

#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WDL_NO_DEFINE_MINMAX
#define WDL_NO_DEFINE_MINMAX
#endif

#include <atomic>
#include <chrono>
#include <cstdint>

#ifdef _WIN32
#include <windows.h>
#else
#include <sys/resource.h>
#include <sys/time.h>
#include <unistd.h>
#endif

#include "reaper_plugin.h"
#include "tk_cpu_load.h"

namespace
{
using Clock = std::chrono::steady_clock;

constexpr int64_t kPeriodNs = 500000000LL;     // a new value at most twice a second
constexpr int kCpuPeriods = 4;                 // cpu is averaged over this many periods
constexpr int64_t kStaleNs = 10000000000LL;    // not asked for longer than this: start over

int (*g_regHook)(bool isAdd, audio_hook_register_t* reg) = nullptr;
bool g_hooked = false;

// audio thread
Clock::time_point g_blockStart;
bool g_inBlock = false;
std::atomic<int64_t> g_busyNs{0};
std::atomic<int64_t> g_blockNs{0};
std::atomic<int64_t> g_peakPpm{0};

int64_t nsSince(Clock::time_point from, Clock::time_point to)
{
    return std::chrono::duration_cast<std::chrono::nanoseconds>(to - from).count();
}

void onAudioBuffer(bool isPost, int len, double srate, audio_hook_register_t*)
{
    if (!isPost)
    {
        g_blockStart = Clock::now();
        g_inBlock = true;
        return;
    }
    if (!g_inBlock) return; // registered halfway a block
    g_inBlock = false;
    if (len <= 0 || srate <= 0.0) return;

    const int64_t busy = nsSince(g_blockStart, Clock::now());
    const int64_t block = static_cast<int64_t>(len * 1e9 / srate);
    if (block <= 0) return;
    g_busyNs.fetch_add(busy, std::memory_order_relaxed);
    g_blockNs.fetch_add(block, std::memory_order_relaxed);
    const int64_t ppm = static_cast<int64_t>(1e6 * static_cast<double>(busy) / static_cast<double>(block));
    if (ppm > g_peakPpm.load(std::memory_order_relaxed)) g_peakPpm.store(ppm, std::memory_order_relaxed);
}

audio_hook_register_t g_hook = { onAudioBuffer, nullptr, nullptr, 0, 0, nullptr };

// processor time of this process, all threads, user + system
bool processNs(int64_t& out)
{
#ifdef _WIN32
    FILETIME created, exited, kernel, user;
    if (!GetProcessTimes(GetCurrentProcess(), &created, &exited, &kernel, &user)) return false;
    const auto ns = [](const FILETIME& f) {
        return static_cast<int64_t>((static_cast<uint64_t>(f.dwHighDateTime) << 32) | f.dwLowDateTime) * 100;
    };
    out = ns(kernel) + ns(user);
    return true;
#else
    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage) != 0) return false;
    const auto ns = [](const struct timeval& t) {
        return static_cast<int64_t>(t.tv_sec) * 1000000000LL + static_cast<int64_t>(t.tv_usec) * 1000LL;
    };
    out = ns(usage.ru_utime) + ns(usage.ru_stime);
    return true;
#endif
}

int coreCount()
{
#ifdef _WIN32
    const DWORD n = GetActiveProcessorCount(ALL_PROCESSOR_GROUPS);
#else
    const long n = sysconf(_SC_NPROCESSORS_ONLN);
#endif
    return n > 0 ? static_cast<int>(n) : 1;
}

// main thread; all scripts share the same measurement
bool TK_GetCpuLoad(double* cpuOut, double* realtimeOut, double* realtimePeakOut)
{
    struct Sample { Clock::time_point at; int64_t used; };
    static Sample samples[kCpuPeriods + 1]; // newest first
    static int sampleCount = 0;
    static Clock::time_point last;
    static int64_t lastBusy = 0, lastBlock = 0;
    static double cpu = 0.0, realtime = 0.0, peak = 0.0;
    static bool started = false, valid = false;

    if (!g_hooked && g_regHook) g_hooked = g_regHook(true, &g_hook) != 0;

    const Clock::time_point now = Clock::now();
    const int64_t wall = started ? nsSince(last, now) : 0;
    if (!started || wall >= kPeriodNs)
    {
        int64_t used = 0;
        if (!processNs(used)) return false;
        const int64_t busy = g_busyNs.load(std::memory_order_relaxed);
        const int64_t block = g_blockNs.load(std::memory_order_relaxed);
        const int64_t peakPpm = g_peakPpm.exchange(0, std::memory_order_relaxed);
        valid = started && wall <= kStaleNs;
        if (!valid) sampleCount = 0;
        for (int i = kCpuPeriods; i > 0; --i) samples[i] = samples[i - 1];
        samples[0] = { now, used };
        if (sampleCount <= kCpuPeriods) ++sampleCount;
        if (valid)
        {
            const Sample& oldest = samples[sampleCount - 1];
            cpu = 100.0 * static_cast<double>(used - oldest.used) / static_cast<double>(nsSince(oldest.at, now)) / coreCount();
            if (cpu < 0.0) cpu = 0.0;
            if (cpu > 100.0) cpu = 100.0;
            const bool audio = block > lastBlock;
            realtime = audio ? 100.0 * static_cast<double>(busy - lastBusy) / static_cast<double>(block - lastBlock) : 0.0;
            peak = audio ? static_cast<double>(peakPpm) / 1e4 : 0.0;
        }
        lastBusy = busy;
        lastBlock = block;
        last = now;
        started = true;
    }
    if (!valid) return false;
    if (cpuOut) *cpuOut = cpu;
    if (realtimeOut) *realtimeOut = realtime;
    if (realtimePeakOut) *realtimePeakOut = peak;
    return true;
}

void* vararg_TK_GetCpuLoad(void** arglist, int numparms)
{
    const auto out = [&](int i) { return arglist && numparms > i ? static_cast<double*>(arglist[i]) : nullptr; };
    return reinterpret_cast<void*>(static_cast<intptr_t>(TK_GetCpuLoad(out(0), out(1), out(2)) ? 1 : 0));
}

const char def_TK_GetCpuLoad[] =
    "bool\0double*,double*,double*\0cpuOut,realtimeOut,realtimePeakOut\0"
    "How busy REAPER is, in percent. cpu: processor use of the whole REAPER process over the last two seconds, 100 = all cores fully used. "
    "realtime: time needed for an audio block compared to its length, averaged (near 100 the sound breaks up); "
    "realtimePeak: the worst single block. New values twice a second, shared by all scripts; call it regularly. "
    "Returns false until there is a first measurement (about half a second after the first call).";
}

bool tkcpu_register(reaper_plugin_info_t* rec)
{
    *reinterpret_cast<void**>(&g_regHook) = rec->GetFunc("Audio_RegHardwareHook");
    if (!g_regHook) return false;
    rec->Register("API_TK_GetCpuLoad", reinterpret_cast<void*>(TK_GetCpuLoad));
    rec->Register("APIvararg_TK_GetCpuLoad", reinterpret_cast<void*>(vararg_TK_GetCpuLoad));
    rec->Register("APIdef_TK_GetCpuLoad", const_cast<char*>(def_TK_GetCpuLoad));
    return true;
}

void tkcpu_unregister(reaper_plugin_info_t* rec)
{
    if (g_hooked && g_regHook) g_regHook(false, &g_hook);
    g_hooked = false;
    if (!rec || !g_regHook) return;
    rec->Register("-API_TK_GetCpuLoad", reinterpret_cast<void*>(TK_GetCpuLoad));
    rec->Register("-APIvararg_TK_GetCpuLoad", reinterpret_cast<void*>(vararg_TK_GetCpuLoad));
    rec->Register("-APIdef_TK_GetCpuLoad", const_cast<char*>(def_TK_GetCpuLoad));
}
