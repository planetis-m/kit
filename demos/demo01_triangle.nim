import std/syncio
import kit
import mesh

proc demo(ev: Event) =
  let w640 = 640
  let h480 = 480
  if ev.init:
    if not render.open(w640, h480, 0.85, 0):
      app.quit(-1)
    discard window.title("mesh triangle + transparent bacgrkound")
  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      # if( dialog.prompt("Exit Game","Are you sure that you want to quit?", 2, "No", "Yes") == 2 )
      app.quit(0) # end the program, reporting success to the OS.
    if emitPtr.`type` == SDL_EVENT_KEY_DOWN:
      # KIT bug: "enter" is not an SDL key name; KIT never sees it
      # KIT bug: "Alt" is not an SDL key name; KIT never sees it
      if keyboard.down(F11) > 0 or
          (keyboard.down(Return) > 0 and
           (keyboard.held(LeftAlt) > 0 or
            keyboard.held(RightAlt) > 0)):
        let current = window.fullscreen(-1)
        discard window.fullscreen(if current: 0 else: 1) # on()
  if ev.tick > 0:
    let size = float32(h480 div 3)
    let c = float2(w640 div 2, h480 div 2)

    let up = float2(c.x, c.y - size * 0.60)
    let left = float2(c.x - size * 0.75, c.y + size * 0.60)
    let right = float2(c.x + size * 0.75, c.y + size * 0.60)

    # Start with a dark blue transparent canvas.
    render.clear(color.hex("#000011bb"))

    # Draw a single triangle with a different color at each vertex.
    mesh.clear()
    mesh.vertex(float2(up.x, up.y), float4(1, 0, 0, 1), float2(0, 0))
    mesh.vertex(float2(left.x, left.y), float4(0, 1, 0, 1), float2(0, 0))
    mesh.vertex(float2(right.x, right.y), float4(0, 0, 1, 1), float2(0, 0))
    mesh.push(0)

    render.present()

app.main(demo, "01_triangle.c")
syncio.quit app.run()
