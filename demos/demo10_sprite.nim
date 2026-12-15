# WIP! WIP! WIP! WIP! come back later

import std/[syncio, strutils]
import kit
import mesh
import sprite

{.feature: "assumeSync".}

const
  WindowWidth = 1456
  WindowHeight = 816

var tex = Texture(0)
var mou = Texture(0)
var spk = Speaker(0)
var bgm = Sample(0)
var mus = Sample(0)

var wheelX: float32 = 0
var wheelY: float32 = 0
var textStr = ""
var prev: float32 = 0
var counter = 0
var rects: seq[Float4] = @[]
var names: seq[string] = @[]
var scripts: seq[string] = @[]
var seen: seq[int] = @[]
var used: seq[int] = @[]
var initialized = false
var lmbOld = 0

proc ddText(x, y: float32; col: string; sc: float32; t: string) =
  let rgba = color.hex(col)
  discard SDL_SetRenderDrawColor(render.handle(), color.r(rgba), color.g(rgba),
    color.b(rgba), 255)
  var scale = sc
  if scale == 0:
    scale = 1
  # KIT's bakx/baky are uninitialized floats; initialize them so a failed
  # SDL_GetRenderScale does not read indeterminate values.
  var bakx: float32 = 0
  var baky: float32 = 0
  discard SDL_GetRenderScale(render.handle(), addr bakx, addr baky)
  discard SDL_SetRenderScale(render.handle(), scale, scale)
  var textBuf = t
  discard SDL_RenderDebugText(render.handle(), x / scale, y / scale,
    toCString(textBuf))
  discard SDL_SetRenderScale(render.handle(), bakx, baky)

# quake style lighting
# format:
#   [SPEED] + [A: lights off (0%), M: normal intensity (100%), Z: double intensity (200%)] ...
# examples:
# style0 = "M"; // Normal steady light.
# style1 = "10MMNMMOMMOMMNONMMONQNMMO"; // Flicker (common for fluorescent lights).
# style2 = "10ABCDEFGHIJKLMNOPQRSTUVWXYZYXWVUTSRQPONMLKJIHGFEDCBA"; // Slow strong pulse.
# style3 = "100MMMMMAAAAAMMMMMAAAAAABCDEFGABCDEFG"; // Candle-like flicker.
# style4 = "10MAMAMAMAMAMA"; // Fast strobe.
# style5 = "10JKLMNOPQRSTUVWXYZYXWVUTSRQPONMLKJ"; // gentle pulse
func parseLeadingInt(s: string): int =
  var i = 0
  var value = 0
  var any = false
  while i < s.len and s[i] in {'0'..'9'}:
    any = true
    value = value * 10 + ord(s[i]) - ord('0')
    inc i
  if any:
    result = value
  else:
    result = 0

proc luma(light: string): float32 =
  var digits = 0
  while digits < light.len and light[digits] in {'0'..'9'}:
    inc digits
  let text = if digits < light.len: substr(light, digits, light.len - 1)
    else: ""
  let speed = parseLeadingInt(light)
  let repeatRate = speed + (if speed == 0: 1 else: 0)
  let index = (int(elapsed.ss() * float64(repeatRate))) mod text.len
  result = float32(ord(text[index]) - ord('A')) /
    float32(ord('M') - ord('A'))

proc demo(ev: Event) =
  if ev.init:
    discard SDL_SetAppMetadata("Example Renderer Geometry", "1.0",
      "com.example.renderer-geometry")

    if not render.open(WindowWidth, WindowHeight, 0.85, 0):
      app.quit(-1)

    discard window.title("audio+sprite+mouse+text")

    tex = texture.open("demos/art/Rusted Music Studio - Assets/Rusted (27).png")
    mou = texture.open("demos/art/Cursor_1.png")

    bgm = audio.open("demos/art/spacelifeNo14.ogg")
    # KIT bug: the asset file is `Dreaming-of-Cyberpunk.ogg` (capital C), so
    # this lowercase path fails on case-sensitive filesystems.
    mus = audio.open("demos/art/Dreaming-of-cyberpunk.ogg")
    spk = speaker.loop(speaker.open(), true)
    discard speaker.play(spk, bgm)

  if ev.quit:
    # KIT bug: only the main texture is closed; `mou`, the audio samples and
    # the speaker are not released.
    texture.close(tex)

  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      if dialog.prompt("Exit Game",
          "Are you sure that you want to quit?", 2, "No", "Yes") == 2:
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
      echo &(int(emitPtr.key.key), " ", int(emitPtr.key.scancode))
    if emitPtr.`type` == SDL_EVENT_MOUSE_WHEEL:
      wheelX = emitPtr.wheel.x
      wheelY = emitPtr.wheel.y
    if emitPtr.`type` == SDL_EVENT_TEXT_INPUT:
      textStr = ""
      let input = emitPtr.text.text
      if input != nil:
        textStr = $input

  if ev.tick > 0:
    # we'll have the triangle grow and shrink over a few seconds.
    let now = uint64(elapsed.ms())
    let direction: float32 = if (now mod 2000) >= 1000: 1 else: -1
    let scale = (float32(int(now mod 1000) - 500) / 500) * direction
    let size = 200 + (200 * scale)
    discard size # KIT computes size but never uses it

    # start with a dark blue canvas.
    render.clear(color.hex("#001"))

    let lit0 = luma("10MMMMMMMMKKLLLL")
    prev = lit0 * 0.05 + prev * 0.95
    let lit = prev
    let tint = float4(lit, lit, lit, 1)

    sprite(uint32(tex), float2(0, 0), float2(WindowWidth, WindowHeight),
      float2(0, 0), tint, 1)

    counter = int(elapsed.ss())
    # Dead code in KIT skipped: if(0) sprite_blit(mou, ...)
    discard counter

    discard mouse.cursor(2)

    if not initialized:
      initialized = true
      rects.add float4(1105, 497, 1149, 555)
      names.add "Lamp|This is my beloved lamp" # if(seen==0) say(Lamp) else say(This is my beloved lamp)
      scripts.add ""
      seen.add 0
      used.add 0

      rects.add float4(920, 510, 1018, 539)
      names.add "Hi-Fi" # info = used ? Oops, the play button is broken now... : Hi-Fi; if(used==1) say(Oh Yeah!), play(bgm)
      scripts.add "My vintage Hi-Fi... with a play button|Oh yeah!|Oops, the play button is broken now..."
      seen.add 0
      used.add 0

    # KIT's right-button block only computed a rect and had its array_push
    # calls commented out; nothing observable to port.

    discard SDL_SetRenderDrawColor(render.handle(), 255, 255, 255,
      5)
    var item = -1
    let mx = int(mouse.get(X))
    let my = int(mouse.get(Y))
    let lmb = int(mouse.get(Left))
    var i = 0
    while i < rects.len:
      if float32(mx) > rects[i].x and float32(mx) < rects[i].z:
        if float32(my) > rects[i].y and float32(my) < rects[i].w:
          item = i
      # Dead code in KIT skipped: if(1) continue; SDL_RenderFillRect(...)
      inc i

    # @todo: LMB -> walk to object or location
    # @todo: LMB while close to object -> examine
    # @todo: RMB while close to object -> use

    let down = if lmbOld < lmb: 1 else: 0
    lmbOld = lmb

    if item >= 0:
      let look = names[item]
      let times = seen[item]
      var counter = 0
      for s in split(look, '|'):
        if counter == times:
          ddText(float32((WindowWidth - s.len * 8 * 4) div 2),
            float32(WindowHeight - 8 * 4), "#ff0", 4,
            &(times, " ", s))
        inc counter

      if scripts[item].len > 0:
        let times = used[item]
        var counter = 0
        for s in split(scripts[item], '|'):
          if counter == times:
            ddText(float32((WindowWidth - s.len * 8 * 4) div 2),
              float32(8), "#ff0", 4, &(times, " ", s))
          inc counter

        if down != 0:
          let cnt = strings.count(scripts[item], '|')
          used[item] = used[item] + 1
          if used[item] > cnt:
            used[item] = cnt

          if used[item] == 1:
            discard speaker.play(spk, mus)

    render.present()

app.main(demo, "10_sprite.c")
syncio.quit app.run()
