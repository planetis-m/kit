## KIT for Nimony: the service façade.
##
## `import kit` gives a program every KIT service, reached the KIT way by
## module name (`render.open(…)`, `keyboard.down(Escape)`, `kit.loop(true)`).
## Raw bindings are not exported: a program that calls SDL imports
## `kit/sdl`, one that calls cimgui imports `kit/ffi/cimgui`.

import kit/[types, color, palette, endian, clock, random,
  strings, thread, timer, trace, dialog, os, file]
import kit/[archive, battery, clipboard, dll, folder, user, locale]
import kit/[language, ease]
import kit/[audio, speaker, listener]
import kit/[display, window, render, texture, image, font, webcam, kitapi]
import kit/[input, keyboard, mouse, gamepad, rumble, touch, gesture]
import kit/[app, imgui, ui, fx, dd]

export types, color, palette, endian, clock, random,
  strings, thread, timer, trace, dialog, os, file
export archive, battery, clipboard, dll, folder, user, locale
export language, ease
export audio, speaker, listener
export display, window, render, texture, image, font, webcam, kitapi
export input, keyboard, mouse, gamepad, rumble, touch, gesture
export app, imgui, ui, fx, dd
