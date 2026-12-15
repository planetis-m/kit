## KIT for Nimony: the service façade.
##
## `import kit` gives a program every KIT service, called without a module
## qualifier (`render.open(…)`, `pressed(Escape)`, `kit.loop(true)`).
## Raw bindings are not exported: a program that calls SDL imports
## `kit/sdl`, one that calls cimgui imports `kit/ffi/cimgui`.

import kit/[types, color, thread, timer, dialog, platform]
import kit/[files, language, ease]
import kit/audio
import kit/[window, render, image, font, kitapi]
import kit/input
import kit/[app, imgui, ui, fx, dd]

export types, color, thread, timer, dialog, platform
export files, language, ease
export audio
export window, render, image, font, kitapi
export input
export app, imgui, ui, fx, dd
