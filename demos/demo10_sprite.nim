# WIP! WIP! WIP! WIP! come back later

import std/[monotimes, parseutils, paths, strutils, syncio, times]
import kit
import kit/sdl
import mesh
import sprite

{.feature: "assumeSync".}

let startMono = getMonoTime()

const
  WindowWidth = 1456
  WindowHeight = 816

var tex = Texture(0)
var mou = Texture(0)
var spk = Speaker(0)
var bgm = Sound(0)
var mus = Sound(0)

var wheelX: float32 = 0
var wheelY: float32 = 0
var textStr = ""
var prev: float32 = 0
var counter = 0
var rects: seq[Vec4] = @[]
var names: seq[string] = @[]
var scripts: seq[string] = @[]
var seen: seq[int] = @[]
var used: seq[int] = @[]
var initialized = false
var lmbOld = false

proc ddText(x, y: float32; col: Color; sc: float32; t: string) =
  discard SDL_SetRenderDrawColor(renderHandle(), r(col), g(col),
    b(col), 255)
  var scale = sc
  if scale == 0:
    scale = 1
  # KIT's bakx/baky are uninitialized floats; initialize them so a failed
  # SDL_GetRenderScale does not read indeterminate values.
  var bakx: float32 = 0
  var baky: float32 = 0
  discard SDL_GetRenderScale(renderHandle(), addr bakx, addr baky)
  discard SDL_SetRenderScale(renderHandle(), scale, scale)
  var t = t
  discard SDL_RenderDebugText(renderHandle(), x / scale, y / scale,
    toCString(t))
  discard SDL_SetRenderScale(renderHandle(), bakx, baky)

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
proc luma(light: string): float32 =
  var speed = 0
  let digits = parseInt(light, speed)
  let text = if digits < light.len: substr(light, digits, light.len - 1)
    else: ""
  if text.len == 0:
    # KIT divides by the empty style's length here; a style with no letters
    # is dark.
    return 0
  let repeatRate = speed + (if speed == 0: 1 else: 0)
  let secs = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9
  let index = (int(secs * float64(repeatRate))) mod text.len
  result = float32(ord(text[index]) - ord('A')) /
    float32(ord('M') - ord('A'))

proc demo(ev: Event) {.raises.} =
  case ev
  of Init:
    discard SDL_SetHint(SDL_HINT_QUIT_ON_LAST_WINDOW_CLOSE, "0")
    discard SDL_SetAppMetadata("Example Renderer Geometry", "1.0",
      "com.example.renderer-geometry")

    openRender(WindowWidth, WindowHeight, area = 0.85)

    windowTitle("audio+sprite+mouse+text")

    tex = openTexture(path("demos/art/Rusted Music Studio - Assets/Rusted (27).png"))
    mou = openTexture(path("demos/art/Cursor_1.png"))

    bgm = openSound(path("demos/art/spacelifeNo14.ogg"))
    # KIT opens `Dreaming-of-cyberpunk.ogg` with the wrong case and plays on
    # without it; the track stays optional.
    try:
      mus = openSound(path("demos/art/Dreaming-of-Cyberpunk.ogg"))
    except ErrorCode:
      mus = Sound(0)
    spk = openSpeaker()
    spk.looping = true
    spk.play(bgm)

  of Sdl(emit, kind):
    case kind
    of WindowCloseRequested:
      if promptDialog("Exit Game",
          "Are you sure that you want to quit?", ["No", "Yes"]) == 2:
        quitApp(QuitSuccess) # end the program, reporting success to the OS.
    of KeyDown:
      # KIT asks for "enter" and "Alt", which SDL does not know.
      if keyDown(F11) or
          (keyDown(Return) and
           (keyHeld(LeftAlt) or
            keyHeld(RightAlt))):
        let current = windowFullscreen()
        windowFullscreen(not current) # on()
      echo &(int(emit.key.key), " ", int(emit.key.scancode))
    of MouseWheel:
      wheelX = emit.wheel.x
      wheelY = emit.wheel.y
    of TextInput:
      textStr = $emit.text.text
    else: discard

  of Tick:
    # we'll have the triangle grow and shrink over a few seconds.
    let now = inMilliseconds(getMonoTime() - startMono)
    let direction: float32 = if (now mod 2000) >= 1000: 1 else: -1
    let scale = (float32(int(now mod 1000) - 500) / 500) * direction
    let size = 200 + (200 * scale)
    discard size # KIT computes size but never uses it

    # start with a dark blue canvas.
    clearRender(rgb(0, 0, 17))

    let lit0 = luma("10MMMMMMMMKKLLLL")
    prev = lit0 * 0.05 + prev * 0.95
    let lit = prev
    let tint = vec4(lit, lit, lit, 1)

    sprite(uint32(tex), vec2(0, 0), vec2(float32(WindowWidth), float32(WindowHeight)),
      vec2(0, 0), tint, 1)

    let counterSecs = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9
    counter = int(counterSecs)
    # Dead code in KIT skipped: if(0) sprite_blit(mou, ...)
    discard counter

    mouseCursor(Crosshair)

    if not initialized:
      initialized = true
      rects.add vec4(1105, 497, 1149, 555)
      names.add "Lamp|This is my beloved lamp" # if(seen==0) say(Lamp) else say(This is my beloved lamp)
      scripts.add ""
      seen.add 0
      used.add 0

      rects.add vec4(920, 510, 1018, 539)
      names.add "Hi-Fi" # info = used ? Oops, the play button is broken now... : Hi-Fi; if(used==1) say(Oh Yeah!), play(bgm)
      scripts.add "My vintage Hi-Fi... with a play button|Oh yeah!|Oops, the play button is broken now..."
      seen.add 0
      used.add 0

    # KIT's right-button block only computed a rect and had its array_push
    # calls commented out; nothing observable to port.

    discard SDL_SetRenderDrawColor(renderHandle(), 255, 255, 255,
      5)
    var item = -1
    let mousePos = mousePosition()
    let mx = int(mousePos.x)
    let my = int(mousePos.y)
    let lmb = mouseHeld(MouseButton.Left)
    for i, r in rects:
      if float32(mx) > r.x and float32(mx) < r.z:
        if float32(my) > r.y and float32(my) < r.w:
          item = i
      # Dead code in KIT skipped: if(1) continue; SDL_RenderFillRect(...)

    # @todo: LMB -> walk to object or location
    # @todo: LMB while close to object -> examine
    # @todo: RMB while close to object -> use

    let down = lmb and not lmbOld
    lmbOld = lmb

    if item >= 0:
      let look = names[item]
      let times = seen[item]
      var counter = 0
      for s in split(look, '|'):
        if counter == times:
          ddText(float32((WindowWidth - s.len * 8 * 4) div 2),
            float32(WindowHeight - 8 * 4), rgb(255, 255, 0), 4,
            &(times, " ", s))
        inc counter

      if scripts[item].len > 0:
        let times = used[item]
        var counter = 0
        for s in split(scripts[item], '|'):
          if counter == times:
            ddText(float32((WindowWidth - s.len * 8 * 4) div 2),
              float32(8), rgb(255, 255, 0), 4, &(times, " ", s))
          inc counter

        if down:
          let cnt = count(scripts[item], '|')
          used[item] = used[item] + 1
          if used[item] > cnt:
            used[item] = cnt

          if used[item] == 1:
            spk.play(mus)

    presentRender()

  of Quit:
    # KIT only closes `tex`; the port closes all resources.
    close(spk)
    close(bgm)
    close(mus)
    close(tex)
    close(mou)
  of Step: discard

syncio.quit runApp(demo, "10_sprite.c")
