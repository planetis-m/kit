/* Build-only Linux compatibility prelude for the KIT reference probe.
 * Included with -include before KIT headers; it changes no KIT runtime behavior. */
#ifndef KITREF_COMPAT_H
#define KITREF_COMPAT_H

#ifndef _GNU_SOURCE
#define _GNU_SOURCE 1
#endif

#include <stdbool.h>
#include <stdlib.h>
#include <unistd.h>
#include <signal.h>
#include <SDL3_ttf/SDL_ttf.h>

/* System SDL3_ttf 3.2.2 lacks these KIT 3.3.0 APIs; shims.c defines no-ops. */
bool TTF_SetFontCharSpacing(TTF_Font *font, int spacing);
int TTF_GetFontCharSpacing(TTF_Font *font);

/* glibc already declares random() and sleep(); parse those headers first, then
 * rename only KIT's service globals so the names no longer clash. */
#define random kit_service_random
#define sleep kit_service_sleep

#endif
