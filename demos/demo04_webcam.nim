import std/syncio
import kit
import kit/sdl
import mesh

proc demo(ev: Event) =
  if ev.init:
    if not openRender(640, 480, area = 0.85):
      quitApp(QuitFailure)
  if ev.kind == Quit:
    quitApp(QuitSuccess)
  if ev.tick > 0:
    let tex = captureWebcam(1) # capture texture from webcam #1

    clearRender(rgb(0, 0, 17))

    mesh.clear()
    mesh.vertex(vec2(0, 0), vec4(1, 1, 1, 1), vec2(0, 0)) # xy, tint, uv
    mesh.vertex(vec2(640, 0), vec4(1, 1, 1, 1), vec2(1, 0)) # xy, tint, uv
    mesh.vertex(vec2(0, 480), vec4(1, 1, 1, 1), vec2(0, 1)) # xy, tint, uv
    mesh.vertex(vec2(640, 480), vec4(1, 1, 1, 1), vec2(1, 1)) # xy, tint, uv
    mesh.quad(0, 1, 2, 3)
    mesh.push(uint32(tex)) # use texture from webcam capture

    presentRender()

syncio.quit runApp(demo, "04_webcam.c")
