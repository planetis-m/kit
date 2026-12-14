#ifndef TDDGIZMO_GLUE_H
#define TDDGIZMO_GLUE_H

#include <math.h>
#include <SDL3/SDL.h>
#include "dd3d.h"

typedef struct TddgizmoRenderer TddgizmoRenderer;

TddgizmoRenderer* tddgizmo_renderer_new(int width, int height);
void tddgizmo_renderer_free(TddgizmoRenderer* r);
SDL_Renderer* tddgizmo_renderer_handle(TddgizmoRenderer* r);
void tddgizmo_renderer_clear(TddgizmoRenderer* r,
                             unsigned char cr, unsigned char cg,
                             unsigned char cb, unsigned char ca);
int tddgizmo_renderer_read(TddgizmoRenderer* r, unsigned char* pixels, int capacity);

#endif
