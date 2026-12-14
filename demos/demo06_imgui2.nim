import std/syncio
import kit

{.feature: "assumeSync".}

# Our state
var showDemoWindow = true
var showAnotherWindow = false
var clearColor = ImVec4(x: 10.0'f32 / 255.0'f32, y: 64.0'f32 / 255.0'f32,
  z: 100.0'f32 / 255.0'f32, w: 1.00'f32)
var hwnd: nil ptr SDL_Window = nil
var renderer: nil ptr SDL_Renderer = nil
var value = 0.0'f32
var counter = 0

# Main code
proc demo(ev: Event) =
  if ev.init:
    # Create window with SDL_Renderer graphics context
    let mainScale = SDL_GetDisplayContentScale(SDL_GetPrimaryDisplay())
    discard mainScale

    let windowFlags = SDL_WINDOW_RESIZABLE or SDL_WINDOW_HIDDEN # or SDL_WINDOW_HIGH_PIXEL_DENSITY

    # if(!render.open(display.width(0),display.height(0),0.85,window_flags)) {
    let w1280 = int(float64(display.width(0)) * 0.85'f64) # 1280
    let h800 = int(float64(display.height(0)) * 0.85'f64) # 800
    if not render.open(w1280, h800, 0.85'f32, windowFlags):
      SDL_Log("cannot create renderer: %s\n", SDL_GetError())
      app.quit(-1)
    hwnd = window.handle()
    renderer = render.handle()

    # discard SDL_SetRenderVSync(renderer, 1)
    # MISSING BINDING: SDL_WINDOWPOS_CENTERED
    # SDL_SetWindowPosition(hwnd, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED)
    discard SDL_ShowWindow(hwnd)

    discard imgui.open()

  # Events
  let emitPtr = ev.emit
  if emitPtr != nil:
    let event = imgui.event(emitPtr)
    if event != nil: # if event consumed
      # process remaining event
      # if (event->type == SDL_EVENT_WINDOW_CLOSE_REQUESTED && event->window.windowID == SDL_GetWindowID(hwnd))
      if event.`type` == SDL_EVENT_QUIT:
        # if( dialog.prompt("Exit app", "Are you sure?", 2, "No", "Yes") == 2 )
        app.quit(0)

  # Main loop
  if ev.tick > 0.0'f32:
    if (SDL_GetWindowFlags(hwnd) and SDL_WINDOW_MINIMIZED) != 0'u64:
      SDL_Delay(10'u32)
    else:
      # MISSING BINDING: SDL_SetRenderDrawColorFloat
      # SDL_SetRenderDrawColorFloat(renderer, clear_color.x, clear_color.y, clear_color.z, clear_color.w)
      discard SDL_RenderClear(renderer)
      # render.clear(color.rgba(255*clear_color.x,255*clear_color.y,255*clear_color.z,255*clear_color.w))

      imgui.begin()

      # MISSING BINDING: ui2_tick (kit.ui2.h API not in src/kit/ui.nim)
      # MISSING BINDING: ui2_demo (kit.ui2.h API not in src/kit/ui.nim)

      # 1. Show the big demo window (Most of the sample code is in igShowDemoWindow()! You can browse its code to learn more about Dear ImGui!).
      if showDemoWindow:
        igShowDemoWindow(addr showDemoWindow)

      # 2. Show a simple window that we create ourselves. We use a Begin/End pair to create a named window.
      discard igBegin("Hello, world!", nil, 0) # Create a window called "Hello, world!" and append into it.

      igText("This is some useful text.") # Display some text (you can use a format strings too)
      discard igCheckbox("Demo Window", addr showDemoWindow) # Edit bools storing our window open/close state
      discard igCheckbox("Another Window", addr showAnotherWindow)

      discard igSliderFloat("Float", addr value, 0.0'f32, 1.0'f32, "%.3f", 0) # Edit 1 float using a slider from 0.0f to 1.0f
      discard igColorEdit4("clear color", addr clearColor.x, 0) # Edit 3 floats representing a color

      if igButton("Button", ImVec2(x: 0.0'f32, y: 0.0'f32)): # Buttons return true when clicked (most widgets return true when edited/activated)
        inc counter
      igSameLine(0.0'f32, -1.0'f32)
      igText("counter = %d", cint(counter))

      let io = igGetIO_Nil()
      igText("Application average %.3f ms/frame (%.1f FPS)",
        1000.0'f32 / io.Framerate, io.Framerate)
      igEnd()

      # 3. Show another simple window.
      if showAnotherWindow:
        discard igBegin("Another Window", addr showAnotherWindow, 0) # Pass a pointer to our bool variable (the window will have a closing button that will clear the bool when clicked)
        igText("Hello from another window!")
        if igButton("Close Me", ImVec2(x: 0.0'f32, y: 0.0'f32)):
          showAnotherWindow = false
        igEnd()

      imgui.finish()

      render.present()

  if ev.quit:
    discard imgui.close()
    app.quit(0)

app.main(demo, "06_imgui2.c")
syncio.quit app.run()
