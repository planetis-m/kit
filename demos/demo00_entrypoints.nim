import std/[smartcli, strutils, syncio]
import kit
import kit/sdl

{.feature: "assumeSync".}

var once3 = true

proc entry1(ev: Event) =
  discard ev
  echo "1st entrypoint in this file. you can call following functions at any time:"
  echo "- quitApp(rc), to quit the app gracefully."
  echo "- reloadApp(), to restart the app if needed."
  # < your code here...
  echo "bye!\n"
  quitApp(QuitSuccess)

proc entry2(ev: Event) =
  discard ev
  echo "2nd entrypoint in this file. user can decide which entrypoint to run via --main=N arg"
  echo "also, this could be run in parallel in addition to previous entrypoint"
  # < your parallel code here...
  echo "bye!\n"
  quitApp(QuitSuccess)

proc entry3(ev: Event) =
  discard ev
  if once3:
    once3 = false
    echo "3rd entrypoint in this file. classic/blocking main loop that:"
    echo "- wont run on emscripten"
    echo "- will freeze rendering and audio while app is being dragged or resized"
    if not openRender(640, 480, area = 0.75):
      quitApp(QuitFailure)
    while kitLoop(true):
      if keyDown(F5):
        reloadApp()
      # KIT's "alt" key name is not known to SDL; the port checks both Alt keys.
      if keyDown(Escape) or
          (keyDown(F4) and
           (keyHeld(LeftAlt) or
            keyHeld(RightAlt))):
        quitApp(QuitSuccess)

      clearRender(rgb(17, 0, 34))
      presentRender()
    echo "bye!\n"
    quitApp(QuitSuccess)

proc entry4(ev: Event) =
  if ev.init:
    echo "4th entrypoint in this file. this one is event based and thus:"
    echo "- can run on emscripten"
    echo "- rendering and audio will work even while window is being dragged or resized"
    if not openRender(640, 480, area = 0.75):
      quitApp(QuitFailure)
  if ev.kind == Quit:
    quitApp(QuitSuccess)
  if ev.tick > 0:
    if keyDown(F5):
      reloadApp()
    # KIT's "alt" key name is not known to SDL; the port checks both Alt keys.
    if keyDown(Escape) or
        (keyDown(F4) and
         (keyHeld(LeftAlt) or
          keyHeld(RightAlt))):
      quitApp(QuitSuccess)

    clearRender(rgb(17, 0, 34))
    presentRender()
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
  registerApp(entry1, "00_entrypoints.c")
  registerApp(entry2, "00_entrypoints.c")
  registerApp(entry3, "00_entrypoints.c")
  registerApp(entry4, "00_entrypoints.c")
  syncio.quit runApp(entry = entry)

main()
