import std/[syncio, paths, strutils, smartcli]
import kit
import kit/sdl

{.feature: "assumeSync".}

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

var
  fontSize: float32 = 18
  fontFiles = @[
    path("demos/res/mplus-1p-medium.ttf"), # "demos/art/fonts/NotoSansCJKjp-Regular.otf"
    path("demos/art/fonts/EmojiOneColor.otf"), # "demos/art/fonts/NotoColorEmoji-Regular.ttf"
    path("c:\\windows\\fonts\\arial.ttf")]
  quality = Blended
  sdf = false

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
  let f = Font(1)
  case event.key.key
  of SDLK_ESCAPE:
    scene.done = true
  of SDLK_A:
    # A: Cycle alignment
    let wrap = font.align(f)
    if wrap == Left:
      font.align(f, Center)
    elif wrap == Center:
      font.align(f, Right)
    elif wrap == Right:
      font.align(f, Left)
  of SDLK_B:
    # B: Toggle bold style
    discard font.bold(f, not font.bold(f))
  of SDLK_I:
    # I: Toggle italic style
    discard font.italic(f, not font.italic(f))
  of SDLK_S:
    # S: Toggle strike-through style
    discard font.strike(f, not font.strike(f))
  of SDLK_U:
    # U: Toggle underline style
    discard font.underline(f, not font.underline(f))
  of SDLK_O:
    # O: Toggle outline
    discard font.outline(f, font.outline(f) xor 1)
  of SDLK_DOWN:
    # DOWN: Increase font size
    discard font.size(f, font.size(f) + 1)
  of SDLK_UP:
    # UP: Decrease font size
    discard font.size(f, font.size(f) - 1)
  of SDLK_H:
    # H: Toggle hinting & pixel grid
    let hint = font.hinting(f)
    echo hint
    if hint == None:
      font.hinting(f, Normal)
    elif hint == Normal:
      font.hinting(f, Light)
    elif hint == Light:
      font.hinting(f, Mono)
    elif hint == Mono:
      font.hinting(f, None)
  of SDLK_R:
    # R: Toggle layout direction
    let dir = font.direction(f)
    if dir == Ltr:
      font.direction(f, Rtl)
    elif dir == Rtl:
      font.direction(f, Ttb)
    elif dir == Ttb:
      font.direction(f, Btt)
    elif dir == Btt:
      font.direction(f, Ltr)
  of SDLK_COMMA:
    # ,: Decrease layout spacing
    discard font.spacing(f, float32(font.spacing(f) - 1))
  of SDLK_PERIOD:
    # .: Increase layout spacing
    discard font.spacing(f, float32(font.spacing(f) + 1))
  else:
    discard

proc demo(ev: Event) =
  discard ev
  var scene = Scene(
    done: false,
    window: nil,
    renderer: nil,
    caption: nil,
    captionRect: SDL_Rect(x: 0, y: 0, w: 0, h: 0),
    messageTex: nil,
    messageRect: SDL_FRect(x: 0, y: 0, w: 0, h: 0))
  let white = color.rgba(200, 100, 0, 255)
  let black = color.rgba(255, 255, 255, 255)

  # Open the font file with the requested point size
  var myfont = font.open(fontSize, fontFiles, sdf = sdf)

  # Create a window
  scene.window = SDL_CreateWindow("font", cint(Width), cint(Height), 0)
  if scene.window == nil:
    syncio.quit(&("cannot create window ", $SDL_GetError()))

  scene.renderer = SDL_CreateRenderer(scene.window, nil) # SDL_GPU_RENDERER
  if scene.renderer == nil:
    syncio.quit("cannot create renderer")
  discard SDL_SetRenderVSync(scene.renderer, 1)

  let engine = TTF_CreateRendererTextEngine(scene.renderer)
  if engine == nil:
    syncio.quit("cannot create ttf renderer")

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
  let text = font.bake(myfont, DefaultText, quality = quality, fg = black,
    bg = white, width = wrapWidth)
  if text == nil:
    syncio.quit(&("Couldn't bake font: ", $SDL_GetError()))
  let textW = int(text.w)
  let textH = int(text.h)
  scene.messageRect.x = float32((Width - textW) div 2)
  scene.messageRect.y = float32((Height - textH) div 2)
  scene.messageRect.w = float32(textW)
  scene.messageRect.h = float32(textH)
  scene.messageTex = SDL_CreateTextureFromSurface(scene.renderer, text)
  SDL_DestroySurface(text)

  # KIT reads text->h after freeing the surface; the port keeps textH above.
  os.log(&("Font is generally ",
    int(TTF_GetFontHeight(font.handle(myfont))), " big, and string is ",
    textH, " big"))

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

  let error = $SDL_GetError()
  if error.len > 0:
    os.log(&("Error(s) found: ", error))

  SDL_DestroyTexture(scene.messageTex)
  TTF_DestroyText(scene.caption)
  TTF_DestroyRendererTextEngine(engine)
  font.close(myfont)
  TTF_Quit()
  SDL_Quit()

  app.quit(0)

proc main() =
  let options = cliapp("""Font demo
Usage: 08_font [options]
Options:
  --size=PT     Font size in points (default 18)
  --font=FILES  Font files to load
  --quality=N   Bake quality 0..3 (default 2)
  --sdf         Use signed distance field rendering
""")
  if options.size.len > 0:
    try:
      fontSize = float32(parseInt(options.size))
    except ErrorCode:
      syncio.quit("--size: not a whole number of points: " & options.size)
  if options.quality.len > 0:
    try:
      let q = parseInt(options.quality)
      if q < 0 or q > 3:
        syncio.quit("--quality: not in 0..3: " & options.quality)
      quality = Quality(q)
    except ErrorCode:
      syncio.quit("--quality: not a number: " & options.quality)
  if options.font.len > 0:
    fontFiles = @[]
    for part in options.font.split({',', ';', '|', '\t', '\n'}):
      fontFiles.add path(part)
  sdf = options.sdf
  app.main(demo, "08_font.c")
  syncio.quit app.run()

main()
