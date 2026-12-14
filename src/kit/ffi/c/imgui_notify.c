/* Compiles KIT's vendored ImGui notification header (3rd_imgui_notify.h)
   against the cimgui C API, using KIT's own allocator headers. */
#include <SDL3/SDL.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

#include "3rd/hey_imgui.h"

#include "kit/kit.common.h"
#include "kit/kit.ifndef.h"
#include "kit/kit.macros.h"

#ifndef strcmpi
#define strcmpi strcasecmp
#endif

/* KIT's kit.alloc.h and kit.zrealloc.h implementation, included the same way
   KIT's kit.h includes them: declarations first, then again with KIT_CODE. */
extern void os_die(const char *msg);
#define KIT_CODE 1
#include "kit/kit.zrealloc.h"
#undef KIT_CODE
#include "kit/kit.alloc.h"
#define KIT_CODE 1
#include "kit/kit.alloc.h"
#undef KIT_CODE
#include "kit/kit.array.h"

/* Hooks installed by imgui.open: the ported elapsed.ms() clock and os.die(). */
static double (*kit_notify_elapsed_ms)(void) = 0;
static void (*kit_notify_os_die)(const char *msg) = 0;

static double kit_notify_now_ms(void) {
    return kit_notify_elapsed_ms();
}

typedef struct KitNotifyElapsed {
    double (*ms)(void);
} KitNotifyElapsed;

static KitNotifyElapsed elapsed = { kit_notify_now_ms };

void os_die(const char *msg) {
    kit_notify_os_die(msg);
}

void KitNotify_SetElapsedMs(double (*fn)(void)) {
    kit_notify_elapsed_ms = fn;
}

void KitNotify_SetOsDie(void (*fn)(const char *msg)) {
    kit_notify_os_die = fn;
}

#define KIT_CODE 1
#include "kits/kit.ui/3rd_imgui_notify.h"

const char *KitNotify_BuildDate(void) {
    return __DATE__;
}

const char *KitNotify_BuildTime(void) {
    return __TIME__;
}
