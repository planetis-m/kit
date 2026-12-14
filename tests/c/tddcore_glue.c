#define KIT_CODE 1
#include "tddcore_glue.h"

struct TddcoreRenderer {
    SDL_Surface* surface;
    SDL_Renderer* renderer;
    int width;
    int height;
};

TddcoreRenderer* tddcore_renderer_new(int width, int height) {
    SDL_Surface* surface = SDL_CreateSurface(width, height,
                                             SDL_PIXELFORMAT_RGBA32);
    if (!surface) {
        SDL_Log("tddcore: SDL_CreateSurface failed: %s", SDL_GetError());
        return NULL;
    }
    SDL_Renderer* renderer = SDL_CreateSoftwareRenderer(surface);
    if (!renderer) {
        SDL_Log("tddcore: SDL_CreateSoftwareRenderer failed: %s",
                SDL_GetError());
        SDL_DestroySurface(surface);
        return NULL;
    }
    TddcoreRenderer* r = (TddcoreRenderer*)SDL_calloc(1, sizeof(*r));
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

void tddcore_renderer_free(TddcoreRenderer* r) {
    if (!r) return;
    SDL_DestroyRenderer(r->renderer);
    SDL_DestroySurface(r->surface);
    SDL_free(r);
}

SDL_Renderer* tddcore_renderer_handle(TddcoreRenderer* r) {
    return r ? r->renderer : NULL;
}

void tddcore_renderer_clear(TddcoreRenderer* r,
                            unsigned char cr, unsigned char cg,
                            unsigned char cb, unsigned char ca) {
    if (!r) return;
    SDL_SetRenderDrawColor(r->renderer, cr, cg, cb, ca);
    SDL_RenderClear(r->renderer);
}

int tddcore_renderer_read(TddcoreRenderer* r, unsigned char* pixels,
                          int capacity) {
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

void ddc_label(dd_vec3 pos, const char* text) {
    dd_label(pos, "%s", text);
}

void ddc_labelTimed(dd_vec3 pos, float lifetime_seconds, const char* text) {
    dd_labelTimed(pos, lifetime_seconds, "%s", text);
}

void ddc_label3d(dd_vec3 pos, float scale, const char* text) {
    dd_label3d(pos, scale, "%s", text);
}

void ddc_label3dTimed(dd_vec3 pos, float scale, float lifetime_seconds,
                      const char* text) {
    dd_label3dTimed(pos, scale, lifetime_seconds, "%s", text);
}

static void ddc_mat_to_flat(const dd_mat4* m, float* out) {
    for (int c = 0; c < 4; ++c)
        for (int row = 0; row < 4; ++row)
            out[c * 4 + row] = m->m[c][row];
}

static void ddc_flat_to_mat(const float* in, dd_mat4* m) {
    SDL_memset(m, 0, sizeof(*m));
    for (int c = 0; c < 4; ++c)
        for (int row = 0; row < 4; ++row)
            m->m[c][row] = in[c * 4 + row];
}

void ddc_m4_identity(float* out) {
    dd_mat4 m = m4_identity();
    ddc_mat_to_flat(&m, out);
}

void ddc_m4_mul_vec4(const float* m, dd_vec4 v, dd_vec4* out) {
    dd_mat4 mat;
    ddc_flat_to_mat(m, &mat);
    *out = m4_mul_vec4(&mat, v);
}

void ddc_m4_mul(const float* a, const float* b, float* out) {
    dd_mat4 ma, mb, r;
    ddc_flat_to_mat(a, &ma);
    ddc_flat_to_mat(b, &mb);
    r = m4_mul(&ma, &mb);
    ddc_mat_to_flat(&r, out);
}

void ddc_m4_lookat(dd_vec3 eye, dd_vec3 target, dd_vec3 up, float* out) {
    dd_mat4 m = m4_lookat(eye, target, up);
    ddc_mat_to_flat(&m, out);
}

void ddc_m4_perspective(float fov_y_deg, float aspect, float near_z,
                        float far_z, float* out) {
    dd_mat4 m = m4_perspective(fov_y_deg, aspect, near_z, far_z);
    ddc_mat_to_flat(&m, out);
}

void ddc_frustum(const float* inv) {
    dd_mat4 m;
    ddc_flat_to_mat(inv, &m);
    dd_frustum(&m);
}

void ddc_project(dd_vec3 p, dd_vec4* out) {
    *out = dd__project(p);
}

void ddc_ndc_to_screen(float nx, float ny, dd_vec2* out) {
    *out = dd__ndc_to_screen(nx, ny);
}
