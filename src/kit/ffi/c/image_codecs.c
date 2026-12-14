#include <SDL3/SDL.h>

/* Same allocator and libc redirections as KIT's kits.c, so every decoder
   allocates with SDL_malloc and image.close can SDL_free the result. */
#define assert      SDL_assert
#define calloc      SDL_calloc
#define malloc      SDL_malloc
#define realloc     SDL_realloc
#define free        SDL_free
#define strlen      SDL_strlen
#define strcmp      SDL_strcmp
#define strncmp     SDL_strncmp
#define strdup      SDL_strdup
#define strtol      SDL_strtol
#define strstr      SDL_strstr
#define strchr      SDL_strchr
#define sscanf      SDL_sscanf
#define memcmp      SDL_memcmp
#define memcpy      SDL_memcpy
#define memmove     SDL_memmove
#define memset      SDL_memset
#define isspace     SDL_isspace
#define isalnum     SDL_isalnum
#define isalpha     SDL_isalpha
#define isdigit     SDL_isdigit
#define atoi        SDL_atoi
#define atof        SDL_atof

#define STB_IMAGE_IMPLEMENTATION
#include "3rd_stb_image.h"

#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "3rd_stb_image_write.h"

#define KOI_IMAGE_IMPLEMENTATION
#include "3rd_koi_image.h"

#define twp_IMPLEMENTATION
#include "3rd_tiny_webp.h"
