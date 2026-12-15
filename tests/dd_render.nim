## Software renderer helper for the dd golden tests.
##
## The golden pixel hashes were recorded through SDL's software renderer under
## the driver settings used by tests/run.sh: SDL_VIDEO_DRIVER=dummy and
## SDL_AUDIO_DRIVER=dummy. Changing SDL or those settings can change the pixels.

import std/assertions
import kit/sdl

type
  DdRenderer* = object
    window*: nil ptr SDL_Window
    renderer*: nil ptr SDL_Renderer

proc newDdRenderer*(width, height: int): DdRenderer =
  var window {.noinit.}: nil ptr SDL_Window
  var renderer {.noinit.}: nil ptr SDL_Renderer
  assert SDL_CreateWindowAndRenderer("dd golden", cint(width), cint(height), 0,
    addr window, addr renderer)
  assert window != nil
  assert renderer != nil
  assert SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND)
  result = DdRenderer(window: window, renderer: renderer)

proc freeDdRenderer*(r: var DdRenderer) =
  if r.renderer != nil:
    SDL_DestroyRenderer(r.renderer)
    r.renderer = nil
  if r.window != nil:
    SDL_DestroyWindow(r.window)
    r.window = nil

proc clearDdRenderer*(r: DdRenderer; cr, cg, cb, ca: uint8) =
  discard SDL_SetRenderDrawColor(r.renderer, cr, cg, cb, ca)
  discard SDL_RenderClear(r.renderer)

proc readDdPixels*(r: DdRenderer): seq[uint8] =
  let raw = SDL_RenderReadPixels(r.renderer, nil)
  assert raw != nil
  let conv = SDL_ConvertSurface(raw, SDL_PIXELFORMAT_RGBA32)
  SDL_DestroySurface(raw)
  assert conv != nil
  let rowBytes = int(conv[].w) * 4
  let total = rowBytes * int(conv[].h)
  result = newSeq[uint8](total)
  let src = cast[ptr UncheckedArray[uint8]](conv[].pixels)
  let pitch = int(conv[].pitch)
  for y in 0 ..< int(conv[].h):
    for x in 0 ..< rowBytes:
      result[y * rowBytes + x] = src[y * pitch + x]
  SDL_DestroySurface(conv)

proc pixelHash*(pixels: seq[uint8]): uint64 =
  ## FNV-1a 64-bit over the RGBA32 bytes.
  var h: uint64 = 0xcbf29ce484222325'u64
  for b in pixels:
    h = h xor uint64(b)
    h = h * 0x100000001b3'u64
  result = h
