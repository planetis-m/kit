import std/syncio
import kit
import kit/sdl
import kit/ffi/cimgui

{.feature: "assumeSync".}

# Our state
var showDemoWindow = true
var showAnotherWindow = false
var clearColor = ImVec4(x: 10 / 255, y: 64 / 255,
  z: 100 / 255, w: 0.50)
var value: float32 = 0
var counter = 0

proc demo(ev: Event) =
  if ev.init:
    let scale: float32 = 0.80
    let screen = displays()[0]
    if not render.open(int(float32(screen.width) * scale),
        int(float32(screen.height) * scale), area = scale):
      app.quit(-1)

    imgui.open()

  # Events
  let emitPtr = ev.emit
  if emitPtr != nil:
    let event = imgui.event(emitPtr)
    if event != nil: # if event consumed
      if event.`type` == SDL_EVENT_QUIT:
        # if( dialog.prompt("Exit app", "Are you sure?", 2, "No", "Yes") == 2 )
        app.quit(0)

  # Main loop
  if ev.tick > 0:
    render.clear(rgb(0, 0, 17))
    imgui.begin()

    # 1. Show the big demo window (Most of the sample code is in igShowDemoWindow()! You can browse its code to learn more about Dear ImGui!).
    if showDemoWindow:
      igShowDemoWindow(addr showDemoWindow)

    # 2. Show a simple window that we create ourselves. We use a Begin/End pair to create a named window.
    discard igBegin("Hello, world!", nil, 0) # Create a window called "Hello, world!" and append into it.

    igText("This is some useful text.") # Display some text (you can use a format strings too)
    discard igCheckbox("Demo Window", addr showDemoWindow) # Edit bools storing our window open/close state
    discard igCheckbox("Another Window", addr showAnotherWindow)

    discard igSliderFloat("Float", addr value, 0, 1, "%.3f", 0) # Edit 1 float using a slider from 0.0f to 1.0f
    discard igColorEdit4("clear color", addr clearColor.x, 0) # Edit 3 floats representing a color

    if igButton("Button", ImVec2(x: 0, y: 0)): # Buttons return true when clicked (most widgets return true when edited/activated)
      inc counter
    igSameLine(0, -1)
    igText("counter = %d", cint(counter))

    let io = igGetIO_Nil()
    igText("Application average %.3f ms/frame (%.1f FPS)",
      1000 / io.Framerate, io.Framerate)
    igEnd()

    # 3. Show another simple window.
    if showAnotherWindow:
      discard igBegin("Another Window", addr showAnotherWindow, 0) # Pass a pointer to our bool variable (the window will have a closing button that will clear the bool when clicked)
      igText("Hello from another window!")
      if igButton("Close Me", ImVec2(x: 0, y: 0)):
        showAnotherWindow = false
      igEnd()

    imgui.finish()

    render.present()

  if ev.quit:
    imgui.close()
    app.quit(0)

app.main(demo, "06_imgui1.c")
syncio.quit app.run()
