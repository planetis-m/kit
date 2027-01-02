## KIT for Nimony: the service façade.
##
## `import kit` gives a program every KIT service, called without a module
## qualifier (`openRender(…)`, `keyDown(Escape)`, `kitLoop(true)`).
## Raw bindings are not exported: a program that calls SDL imports
## `kit/sdl`, one that calls cimgui imports `kit/ffi/cimgui`.

import kit/[audio, color, dialog, ease, errors, files, font, geometry, image, input, kitapi, language, platform,
  render, springs, thread, timer, types, window]
import kit/[app, dd, fx, imgui, ui]

export audio, color, dialog, ease, errors, files, font, geometry, image, input, kitapi, language,
  platform, render, springs, thread, timer, types, window
export app, dd, fx, imgui, ui
