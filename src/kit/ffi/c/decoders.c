#include <SDL3/SDL.h>

#define DR_WAV_IMPLEMENTATION
#include <3rd_dr_wav.h>

#define DR_MP3_IMPLEMENTATION
#define DRMP3_MALLOC     SDL_malloc
#define DRMP3_REALLOC    SDL_realloc
#define DRMP3_FREE       SDL_free
#include <3rd_dr_mp3.h>

#define DR_FLAC_IMPLEMENTATION
#include <3rd_dr_flac.h>

/* Generated C includes 3rd_stb_vorbis.c with STB_VORBIS_HEADER_ONLY for the
   declarations; this translation unit compiles the implementation. */
#undef STB_VORBIS_HEADER_ONLY
#define error stbv_error
#include <3rd_stb_vorbis.c>
#undef error
#undef L
#undef R
#undef C
