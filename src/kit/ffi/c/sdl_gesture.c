#include <SDL3/SDL.h>
#define SDL_GESTURE_IMPLEMENTATION
#include <3rd_sdl_gesture.h>

/* GestureProcessEvent is static in the vendored header. KIT calls it directly
   from input_pump_event, so expose it through this glue translation unit. */
void Kit_GestureProcessEvent(const SDL_Event *e) {
    GestureProcessEvent(e);
}
