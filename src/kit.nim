## KIT for Nimony: the service façade.
##
## `import kit` gives a program every KIT service, reached the KIT way by
## module name (`render.open(…)`, `keyboard.down("escape")`, `kit.loop(true)`),
## plus the raw SDL3, SDL_GPU, SDL3_ttf, OpenAL, SDL_net and cimgui bindings that KIT demos
## call directly.

import kit/ffi/[sdl_core, sdl_runtime, sdl_system, sdl_video, sdl_input,
  sdl_gesture, sdl_gpu, cimgui, ttf, net, al, stb, vendor]
import kit/[types, asserts, color, palette, endian, elapsed, sleep, random,
  strings, thread, timer, trace, dialog, os, file]
import kit/[archive, battery, clipboard, dll, folder, user, locale]
import kit/[json, xml, language, ease]
import kit/[audio, speaker, listener]
import kit/[display, window, render, texture, image, font, webcam, kitapi]
import kit/[input, keyboard, mouse, gamepad, rumble, touch, gesture]
import kit/[app, imgui, ui, fx, dd, debugdraw]

export sdl_core, sdl_runtime, sdl_system, sdl_video, sdl_input, sdl_gesture,
  sdl_gpu, cimgui, ttf, net, al, stb, vendor
export types, asserts, color, palette, endian, elapsed, sleep, random,
  strings, thread, timer, trace, dialog, os, file
export archive, battery, clipboard, dll, folder, user, locale
export json, xml, language, ease
export audio, speaker, listener
export display, window, render, texture, image, font, webcam, kitapi
export input, keyboard, mouse, gamepad, rumble, touch, gesture
export app, imgui, ui, fx, dd, debugdraw
