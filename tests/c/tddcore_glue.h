#ifndef TDDCORE_GLUE_H
#define TDDCORE_GLUE_H

#include <math.h>
#include <SDL3/SDL.h>
#include "dd3d.h"

typedef struct TddcoreRenderer TddcoreRenderer;

TddcoreRenderer* tddcore_renderer_new(int width, int height);
void tddcore_renderer_free(TddcoreRenderer* r);
SDL_Renderer* tddcore_renderer_handle(TddcoreRenderer* r);
void tddcore_renderer_clear(TddcoreRenderer* r,
                            unsigned char cr, unsigned char cg,
                            unsigned char cb, unsigned char ca);
int tddcore_renderer_read(TddcoreRenderer* r, unsigned char* pixels,
                          int capacity);

/* Variadic text wrappers taking one finished string. */
void ddc_label(dd_vec3 pos, const char* text);
void ddc_labelTimed(dd_vec3 pos, float lifetime_seconds, const char* text);
void ddc_label3d(dd_vec3 pos, float scale, const char* text);
void ddc_label3dTimed(dd_vec3 pos, float scale, float lifetime_seconds,
                      const char* text);

/* Static inline math helpers and internal projection, as C symbols.
   Matrices cross the interface as 16 floats in column-major m[col][row]
   order, avoiding Nimony's wrapper layout for nested array struct fields. */
void ddc_m4_identity(float* out);
void ddc_m4_mul_vec4(const float* m, dd_vec4 v, dd_vec4* out);
void ddc_m4_mul(const float* a, const float* b, float* out);
void ddc_m4_lookat(dd_vec3 eye, dd_vec3 target, dd_vec3 up, float* out);
void ddc_m4_perspective(float fov_y_deg, float aspect, float near_z,
                        float far_z, float* out);
void ddc_frustum(const float* inv);
void ddc_project(dd_vec3 p, dd_vec4* out);
void ddc_ndc_to_screen(float nx, float ny, dd_vec2* out);

#endif
