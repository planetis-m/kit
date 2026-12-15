import std/syncio
import kit
import kit/sdl
import mesh

proc demo(ev: Event) =
  if ev.init:
    if not render.open(640, 480, area = 0.85):
      app.quit(-1)
  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      app.quit(0)
  if ev.tick > 0:
    let tex = webcam.capture(1) # capture texture from webcam #1

    render.clear(color.hex("#001"))

    mesh.clear()
    mesh.vertex(float2(0, 0), float4(1, 1, 1, 1), float2(0, 0)) # xy, tint, uv
    mesh.vertex(float2(640, 0), float4(1, 1, 1, 1), float2(1, 0)) # xy, tint, uv
    mesh.vertex(float2(0, 480), float4(1, 1, 1, 1), float2(0, 1)) # xy, tint, uv
    mesh.vertex(float2(640, 480), float4(1, 1, 1, 1), float2(1, 1)) # xy, tint, uv
    mesh.quad(0, 1, 2, 3)
    mesh.push(uint32(tex)) # use texture from webcam capture

    render.present()

app.main(demo, "04_webcam.c")
syncio.quit app.run()
