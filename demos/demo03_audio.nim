import std/[syncio, math, strutils]
import kit

proc demo(ev: Event) =
  discard ev
  var sample = audio.open(os.arg("--audio=demos/art/tada.wav"))
  if sample == Sample(0'u32):
    os.die("cannot load audio file")

  listener.position([0.0'f32, 0.0'f32, 0.0'f32])

  var pos = [10.0'f32, 0.0'f32, 10.0'f32]
  var source = speaker.open(pos)
  discard speaker.play(source, sample)

  var t = -elapsed.ss()

  while speaker.playing(source) != Speaker(0'u32):
    pos[0] = float32(sin(elapsed.ss()) * 10.0)
    pos[2] = float32(cos(elapsed.ss()) * 10.0)
    discard speaker.position(source, pos)
    sleep.ms(16.0)

  t += elapsed.ss()
  var timeStr = formatFloat(t, ffDecimal, 2)
  while timeStr.len < 5:
    timeStr = " " & timeStr
  echo &(timeStr, "s")

  speaker.close(source)
  audio.close(sample)

  app.quit(0)

app.main(demo, "03_audio.c")
syncio.quit app.run()
