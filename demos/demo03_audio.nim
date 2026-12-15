import std/[syncio, math, paths, strutils, smartcli, times]
import kit

{.feature: "assumeSync".}

var audioFile = path("demos/art/tada.wav")

proc demo(ev: Event) =
  discard ev
  var sample = audio.open(audioFile)
  if sample == Sample(0):
    syncio.quit("cannot load audio file")

  listener.position([0'f32, 0, 0])

  var pos: array[3, float32] = [10, 0, 10]
  var source = speaker.open(pos)
  discard speaker.play(source, sample)

  var t = -clock.seconds()

  while speaker.playing(source) != Speaker(0):
    pos[0] = float32(sin(clock.seconds()) * 10)
    pos[2] = float32(cos(clock.seconds()) * 10)
    discard speaker.position(source, pos)
    clock.sleep(initDuration(milliseconds = 16))

  t += clock.seconds()
  var timeStr = formatFloat(t, ffDecimal, 2)
  while timeStr.len < 5:
    timeStr = " " & timeStr
  echo &(timeStr, "s")

  speaker.close(source)
  audio.close(sample)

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
