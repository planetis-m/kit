#include <SDL3/SDL.h>

/* SDL's asserts are macros, so they have no symbol to link against. */
void kit_assert(bool condition) { SDL_assert(condition); }
void kit_assert_release(bool condition) { SDL_assert_release(condition); }
