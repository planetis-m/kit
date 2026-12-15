import std/[syncio, math, monotimes, paths, strutils, smartcli]
from std/os import sleep
import kit

{.feature: "assumeSync".}

let startMono = getMonoTime()

var audioFile = path("demos/art/tada.wav")

proc demo(ev: Event) =
  discard ev
  var sample = loadSound(audioFile)
  if sample == Sound(0):
    syncio.quit("cannot load audio file")

  setListenerPosition(vec3(0, 0, 0))

  var pos = vec3(10, 0, 10)
  var source = newSpeaker(pos)
  source.play(sample)

  var t = -float64(inNanoseconds(getMonoTime() - startMono)) / 1e9

  while source.playing:
    pos.x = float32(sin(float64(inNanoseconds(getMonoTime() - startMono)) / 1e9) * 10)
    pos.z = float32(cos(float64(inNanoseconds(getMonoTime() - startMono)) / 1e9) * 10)
    source.position = pos
    sleep(16)

  t += float64(inNanoseconds(getMonoTime() - startMono)) / 1e9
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
