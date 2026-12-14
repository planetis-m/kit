#define KIT_CODE 1
#include "tddgizmo_glue.h"

struct TddgizmoRenderer {
    SDL_Surface* surface;
    SDL_Renderer* renderer;
    int width;
    int height;
};

TddgizmoRenderer* tddgizmo_renderer_new(int width, int height) {
    SDL_Surface* surface = SDL_CreateSurface(width, height, SDL_PIXELFORMAT_RGBA32);
    if (!surface) {
        SDL_Log("tddgizmo: SDL_CreateSurface failed: %s", SDL_GetError());
        return NULL;
    }
    SDL_Renderer* renderer = SDL_CreateSoftwareRenderer(surface);
    if (!renderer) {
        SDL_Log("tddgizmo: SDL_CreateSoftwareRenderer failed: %s", SDL_GetError());
        SDL_DestroySurface(surface);
        return NULL;
    }
    TddgizmoRenderer* r = (TddgizmoRenderer*)SDL_calloc(1, sizeof(*r));
    if (!r) {
        SDL_DestroyRenderer(renderer);
        SDL_DestroySurface(surface);
        return NULL;
    }
    r->surface = surface;
    r->renderer = renderer;
    r->width = width;
    r->height = height;
    SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
    return r;
}

void tddgizmo_renderer_free(TddgizmoRenderer* r) {
    if (!r) return;
    SDL_DestroyRenderer(r->renderer);
    SDL_DestroySurface(r->surface);
    SDL_free(r);
}

SDL_Renderer* tddgizmo_renderer_handle(TddgizmoRenderer* r) {
    return r ? r->renderer : NULL;
}

void tddgizmo_renderer_clear(TddgizmoRenderer* r,
                             unsigned char cr, unsigned char cg,
                             unsigned char cb, unsigned char ca) {
    if (!r) return;
    SDL_SetRenderDrawColor(r->renderer, cr, cg, cb, ca);
    SDL_RenderClear(r->renderer);
}

int tddgizmo_renderer_read(TddgizmoRenderer* r, unsigned char* pixels, int capacity) {
    if (!r || !pixels) return 0;
    SDL_Surface* raw = SDL_RenderReadPixels(r->renderer, NULL);
    if (!raw) return 0;
    SDL_Surface* conv = SDL_ConvertSurface(raw, SDL_PIXELFORMAT_RGBA32);
    SDL_DestroySurface(raw);
    if (!conv) return 0;
    int rowBytes = conv->w * 4;
    int total = rowBytes * conv->h;
    if (capacity < total) {
        SDL_DestroySurface(conv);
        return 0;
    }
    for (int y = 0; y < conv->h; ++y) {
        SDL_memcpy(pixels + y * rowBytes,
                   (unsigned char*)conv->pixels + y * conv->pitch,
                   (size_t)rowBytes);
    }
    SDL_DestroySurface(conv);
    return total;
}
