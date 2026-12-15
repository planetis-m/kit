import std/[syncio, strutils, smartcli]
import kit
import kit/sdl

{.feature: "assumeSync".}

var once3 = true

proc entry1(ev: Event) =
  discard ev
  echo "1st entrypoint in this file. you can call following functions at any time:"
  echo "- app.quit(rc), to quit the app gracefully."
  echo "- app.reload(), to restart the app if needed."
  # < your code here...
  echo "bye!\n"
  app.quit(0)

proc entry2(ev: Event) =
  discard ev
  echo "2nd entrypoint in this file. user can decide which entrypoint to run via --main=N arg"
  echo "also, this could be run in parallel in addition to previous entrypoint"
  # < your parallel code here...
  echo "bye!\n"
  app.quit(0)

proc entry3(ev: Event) =
  discard ev
  if once3:
    once3 = false
    echo "3rd entrypoint in this file. classic/blocking main loop that:"
    echo "- wont run on emscripten"
    echo "- will freeze rendering and audio while app is being dragged or resized"
    if not render.open(640, 480, area = 0.75):
      app.quit(-1)
    while kit.loop(true):
      if keyboard.down(F5) > 0:
        app.reload()
      # KIT's "alt" key name is not known to SDL; the port checks both Alt keys.
      if keyboard.down(Escape) > 0 or
          (keyboard.down(F4) > 0 and
           (keyboard.held(LeftAlt) > 0 or
            keyboard.held(RightAlt) > 0)):
        app.quit(0)

      render.clear(color.hex("#102"))
      render.present()
    echo "bye!\n"
    app.quit(0)

proc entry4(ev: Event) =
  if ev.init:
    echo "4th entrypoint in this file. this one is event based and thus:"
    echo "- can run on emscripten"
    echo "- rendering and audio will work even while window is being dragged or resized"
    if not render.open(640, 480, area = 0.75):
      app.quit(-1)
  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      app.quit(0)
  if ev.tick > 0:
    if keyboard.down(F5) > 0:
      app.reload()
    # KIT's "alt" key name is not known to SDL; the port checks both Alt keys.
    if keyboard.down(Escape) > 0 or
        (keyboard.down(F4) > 0 and
         (keyboard.held(LeftAlt) > 0 or
          keyboard.held(RightAlt) > 0)):
      app.quit(0)

    render.clear(color.hex("#102"))
    render.present()
  if ev.quit:
    echo "bye!\n"

proc main() =
  let options = cliapp("""Entry points demo
Usage: 00_entrypoints [options]
Options:
  --main=N  Entry point index to run
""")
  var entry = -1
  if options.main.len > 0:
    try:
      entry = parseInt(options.main)
    except ErrorCode:
      syncio.quit("--main: not a number: " & options.main)
  app.main(entry1, "00_entrypoints.c")
  app.main(entry2, "00_entrypoints.c")
  app.main(entry3, "00_entrypoints.c")
  app.main(entry4, "00_entrypoints.c")
  syncio.quit app.run(entry = entry)

main()
