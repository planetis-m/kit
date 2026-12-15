import std/syncio
import kit
import kit/sdl
import mesh

proc demo(ev: Event) =
  const W640 = 640
  const H480 = 480
  if ev.init:
    if not openRender(W640, H480, area = 0.85):
      quitApp(QuitFailure)
    windowTitle("mesh triangle + transparent bacgrkound")
  if ev.kind == Quit:
    # if( dialog.prompt("Exit Game","Are you sure that you want to quit?", 2, "No", "Yes") == 2 )
    quitApp(QuitSuccess) # end the program, reporting success to the OS.
  if ev.kind == KeyDown:
    # KIT asks for "enter" and "Alt", which SDL does not know.
    if keyDown(F11) or
        (keyDown(Return) and
         (keyHeld(LeftAlt) or
          keyHeld(RightAlt))):
      let current = windowFullscreen()
      windowFullscreen(not current) # on()
  if ev.tick > 0:
    let size = float32(H480 div 3)
    let c = vec2(float32(W640 div 2), float32(H480 div 2))

    let up = c - vec2(0, size * 0.60)
    let left = c + vec2(-(size * 0.75), size * 0.60)
    let right = c + vec2(size * 0.75, size * 0.60)

    # Start with a dark blue transparent canvas.
    clearRender(rgba(0'u8, 0'u8, 17'u8, 187'u8))

    # Draw a single triangle with a different color at each vertex.
    mesh.clear()
    mesh.vertex(up, vec4(1, 0, 0, 1), vec2(0, 0))
    mesh.vertex(left, vec4(0, 1, 0, 1), vec2(0, 0))
    mesh.vertex(right, vec4(0, 0, 1, 1), vec2(0, 0))
    mesh.push(0)

    presentRender()

syncio.quit runApp(demo, "01_triangle.c")
