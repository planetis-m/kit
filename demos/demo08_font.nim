import std/[syncio, parseutils]
import kit

const
  Help = """
B    Toggle bold
A    Toggle alignment
R    Toggle layout direction
I    Toggle italic
O    Toggle outline
U    Toggle underline
S    Toggle strike-through
H    Toggle hinting & pixel grid
UP   Decrease font size
DOWN Increase font size
,    Decrease spacing
.    Increase spacing
"""
  # Mixed English, Chinese, Hebrew, and emoji text
  DefaultText = """
The quick brown fox
jumped over the 学习某课程必读的
אבג 😉🥰💀✌️🌴🐢🐐🍄🍻👑📸😬"""
  MaxFallbacks = 4
  Width = 640
  Height = 480
  MyFont = "demos/res/mplus-1p-medium.ttf" # "demos/art/fonts/NotoSansCJKjp-Regular.otf"
  MyEmoji = "demos/art/fonts/EmojiOneColor.otf" # "demos/art/fonts/NotoColorEmoji-Regular.ttf"

type
  Scene = object
    done: bool
    window: nil ptr SDL_Window
    renderer: nil ptr SDL_Renderer

    # dynamic
    caption: nil ptr TTF_Text
    captionRect: SDL_Rect

    # baked
    messageTex: nil ptr SDL_Texture
    messageRect: SDL_FRect

proc drawScene(scene: var Scene; rgba: uint32) =
  let renderer = scene.renderer

  # Clear the background to background color
  discard SDL_SetRenderDrawColor(renderer, color.r(rgba), color.g(rgba),
    color.b(rgba), color.a(rgba))
  discard SDL_RenderClear(renderer)

  # update text (1)
  discard TTF_DrawRendererText(scene.caption, float32(scene.captionRect.x),
    float32(scene.captionRect.y))

  # blit baked texture (2)
  discard SDL_RenderTexture(renderer, scene.messageTex, nil,
    addr scene.messageRect)

  discard SDL_RenderPresent(renderer)

proc adjustTextOffset(text: nil ptr TTF_Text; xoffset, yoffset: int) =
  var x = cint(0)
  var y = cint(0)

  discard TTF_GetTextPosition(text, addr x, addr y)
  x += cint(xoffset)
  y += cint(yoffset)
  discard TTF_SetTextPosition(text, x, y)

proc handleKeyDown(scene: var Scene; event: ptr SDL_Event) =
  let f = Font(1'u32)
  case event.key.key
  of SDLK_ESCAPE:
    scene.done = true
  of SDLK_A:
    # A: Cycle alignment
    let wrap = font.align(f)
    if wrap == 'l':
      discard font.align(f, "c")
    elif wrap == 'c':
      discard font.align(f, "r")
    elif wrap == 'r':
      discard font.align(f, "l")
  of SDLK_B:
    # B: Toggle bold style
    discard font.bold(f, if font.bold(f): 0 else: 1)
  of SDLK_I:
    # I: Toggle italic style
    discard font.italic(f, if font.italic(f): 0 else: 1)
  of SDLK_S:
    # S: Toggle strike-through style
    discard font.strike(f, if font.strike(f): 0 else: 1)
  of SDLK_U:
    # U: Toggle underline style
    discard font.underline(f, if font.underline(f): 0 else: 1)
  of SDLK_O:
    # O: Toggle outline
    discard font.outline(f, font.outline(f) xor 1)
  of SDLK_DOWN:
    # DOWN: Increase font size
    discard font.size(f, font.size(f, -1.0'f32) + 1.0'f32)
  of SDLK_UP:
    # UP: Decrease font size
    discard font.size(f, font.size(f, -1.0'f32) - 1.0'f32)
  of SDLK_H:
    # H: Toggle hinting & pixel grid
    let hint = font.hinting(f)
    echo hint
    if hint == '0':
      discard font.hinting(f, "n")
    elif hint == 'n':
      discard font.hinting(f, "l")
    elif hint == 'l':
      discard font.hinting(f, "m")
    elif hint == 'm':
      discard font.hinting(f, "0")
  of SDLK_R:
    # R: Toggle layout direction
    let dir = font.direction(f)
    if dir == 'l':
      discard font.direction(f, "r")
    elif dir == 'r':
      discard font.direction(f, "t")
    elif dir == 't':
      discard font.direction(f, "b")
    elif dir == 'b':
      discard font.direction(f, "l")
  of SDLK_COMMA:
    # ,: Decrease layout spacing
    discard font.spacing(f, float32(font.spacing(f, 0.5'f32) - 1))
  of SDLK_PERIOD:
    # .: Increase layout spacing
    discard font.spacing(f, float32(font.spacing(f, 0.5'f32) + 1))
  else:
    discard

proc demo(ev: Event) =
  discard ev
  var scene = Scene(
    done: false,
    window: nil,
    renderer: nil,
    caption: nil,
    captionRect: SDL_Rect(x: 0'i32, y: 0'i32, w: 0'i32, h: 0'i32),
    messageTex: nil,
    messageRect: SDL_FRect(x: 0.0'f32, y: 0.0'f32, w: 0.0'f32, h: 0.0'f32))
  let white = color.rgba(200, 100, 0, 255)
  let black = color.rgba(255, 255, 255, 255)

  var i = 1
  while i < os.argc() and os.argv(i).len > 0 and os.argv(i)[0] == '-':
    inc i
  # KIT's C demo adjusts argv/argc here but never reads them afterwards.

  # Open the font file with the requested point size
  var size = 0.0'f64
  discard parseutils.parseFloat(os.arg("--size=18.0"), size)
  let fontFiles = os.arg("--font=" & MyFont & "," & MyEmoji &
    ",c:\\windows\\fonts\\arial.ttf")
  var myfont = font.open(float32(size), fontFiles)

  # Create a window
  scene.window = SDL_CreateWindow("font", cint(Width), cint(Height), 0'u64)
  if scene.window == nil:
    os.die(&("cannot create window ", SDL_GetError()))

  scene.renderer = SDL_CreateRenderer(scene.window, nil) # SDL_GPU_RENDERER
  if scene.renderer == nil:
    os.die("cannot create renderer")
  discard SDL_SetRenderVSync(scene.renderer, 1'i32)

  let engine = TTF_CreateRendererTextEngine(scene.renderer)
  if engine == nil:
    os.die("cannot create ttf renderer")

  # Show which font file we're looking at
  var captionText = &("Font test\n", DefaultText, "\n", Help)
  scene.caption = TTF_CreateText(engine, font.handle(myfont),
    toCString(captionText), csize_t(0))
  discard TTF_SetTextColor(scene.caption, color.r(black), color.g(black),
    color.b(black), color.a(black))
  scene.captionRect.x = 4
  scene.captionRect.y = 4
  discard TTF_GetTextSize(scene.caption, addr scene.captionRect.w,
    addr scene.captionRect.h)

  # Render and center the message
  let wrapWidth = 0
  var quality = 0
  discard parseutils.parseInt(os.arg("--quality=2"), quality)
  let text = font.bake(myfont, quality, black, white, wrapWidth, DefaultText)
  if text == nil:
    os.die(&("Couldn't bake font: ", SDL_GetError()))
  let textW = int(text.w)
  let textH = int(text.h)
  scene.messageRect.x = float32((Width - textW) div 2)
  scene.messageRect.y = float32((Height - textH) div 2)
  scene.messageRect.w = float32(textW)
  scene.messageRect.h = float32(textH)
  scene.messageTex = SDL_CreateTextureFromSurface(scene.renderer, text)
  SDL_DestroySurface(text)

  # KIT bug: text->h is read after SDL_DestroySurface(text) above.
  SDL_Log("Font is generally %d big, and string is %d big",
    TTF_GetFontHeight(font.handle(myfont)), textH)

  # Wait for a keystroke, and blit text on mouse press
  while not scene.done:
    var event {.noinit.}: SDL_Event
    while SDL_PollEvent(addr event):
      # SDL_ConvertEventToRenderCoordinates(scene.renderer, &event);

      if event.`type` == SDL_EVENT_QUIT:
        scene.done = true
      elif event.`type` == SDL_EVENT_KEY_DOWN:
        handleKeyDown(scene, addr event)

    drawScene(scene, white)

  let error = SDL_GetError()
  if error != nil and error[0] != '\0':
    SDL_Log("Error(s) found: %s", error)

  SDL_DestroyTexture(scene.messageTex)
  TTF_DestroyText(scene.caption)
  TTF_DestroyRendererTextEngine(engine)
  font.close(myfont)
  TTF_Quit()
  SDL_Quit()

  app.quit(0)

app.main(demo, "08_font.c")
syncio.quit app.run()
