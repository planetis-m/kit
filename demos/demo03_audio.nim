import std/[syncio, math, paths, strutils, smartcli, times]
import kit

{.feature: "assumeSync".}

var audioFile = path("demos/art/tada.wav")

proc demo(ev: Event) =
  discard ev
  var sample = loadSound(audioFile)
  if sample == Sound(0):
    syncio.quit("cannot load audio file")

  setListenerPosition([0'f32, 0, 0])

  var pos: array[3, float32] = [10, 0, 10]
  var source = newSpeaker(pos)
  source.play(sample)

  var t = -clock.seconds()

  while source.playing:
    pos[0] = float32(sin(clock.seconds()) * 10)
    pos[2] = float32(cos(clock.seconds()) * 10)
    source.position = pos
    clock.sleep(initDuration(milliseconds = 16))

  t += clock.seconds()
  var timeStr = formatFloat(t, ffDecimal, 2)
  while timeStr.len < 5:
    timeStr = " " & timeStr
  echo &(timeStr, "s")

  close(source)
  close(sample)

  app.quit(0)

proc main() =
  let options = cliapp("""Audio demo
Usage: 03_audio [options]
Options:
  --audio=FILE  Audio file to play (default demos/art/tada.wav)
""")
  if options.audio.len > 0:
    audioFile = path(options.audio)
  app.main(demo, "03_audio.c")
  syncio.quit app.run()

main()
