# demo that displays keyboard, mouse, gamepad, touch and high-level input bindings.
# @todo: showcase rumble api
# - rlyeh, public domain

import std/[syncio, strutils]
import kit
import kit/sdl
import kit/ffi/cimgui

{.feature: "assumeSync".}

var bindingsReady = false
var jumpKb = true
var unbound = false
var bx: float32 = 400
var by: float32 = 500

# ---------------------------------------------------------------------------
# tiny colored rectangle helper

proc drawRect(x, y, w, h: float32; col: Color) =
  discard SDL_SetRenderDrawColor(render.handle(), r(col), g(col),
    b(col), a(col))
  var r = SDL_FRect(x: x, y: y, w: w, h: h)
  discard SDL_RenderFillRect(render.handle(), addr r)

proc drawRectb(x, y, w, h: float32; col: Color) =
  discard SDL_SetRenderDrawColor(render.handle(), r(col), g(col),
    b(col), a(col))
  var r = SDL_FRect(x: x, y: y, w: w, h: h)
  discard SDL_RenderRect(render.handle(), addr r)

# ---------------------------------------------------------------------------
# label shorthand via imgui

func fmt1(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 1)

func fmt2(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 2)

func fmt3(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 3)

proc label(s: string) =
  var s = s
  igText("%s", toCString(s))

proc coloredLabel(r, g, b: float32; s: string) =
  var s = s
  igTextColored(ImVec4(x: r, y: g, z: b, w: 1), "%s", toCString(s))

# ---------------------------------------------------------------------------
# section helpers

proc section(title: string) =
  igSeparator()
  var title = title
  igTextColored(ImVec4(x: 1, y: 0.8, z: 0.2, w: 1),
    "[ %s ]", toCString(title))

# ---------------------------------------------------------------------------
# key indicator: a small colored pill per key

proc keyPill(labelStr: string; val: bool) =
  let col = if val: rgb(68, 255, 136) else: rgb(68, 68, 68)
  let cr = float32(r(col)) / 255
  let cg = float32(g(col)) / 255
  let cb = float32(b(col)) / 255
  igPushStyleColor_Vec4(ImGuiCol_Button,
    ImVec4(x: cr, y: cg, z: cb, w: 0.9))
  igPushStyleColor_Vec4(ImGuiCol_ButtonHovered,
    ImVec4(x: cr, y: cg, z: cb, w: 1))
  igPushStyleColor_Vec4(ImGuiCol_ButtonActive,
    ImVec4(x: cr, y: cg, z: cb, w: 1))
  var labelStr = labelStr
  discard igButton(toCString(labelStr), ImVec2(x: 0, y: 0))
  igPopStyleColor(3)
  igSameLine(0, -1)

# ---------------------------------------------------------------------------
# draw the mouse cursor visualisation

proc drawMouseVis(ox, oy: float32) =
  discard ox
  discard oy
  let pos = mousePosition()
  let mx = pos.x
  let my = pos.y
  # crosshair at mouse position
  let col = if held(MouseButton.Left): rgb(255, 136, 68)
    elif held(MouseButton.Right): rgb(68, 136, 255)
    else: rgb(255, 255, 255)
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowSize(window.handle(), addr w, addr h)
  let px = mx # already raw pixels
  let py = my
  drawRect(px - 8, py - 1, 16, 2, col)
  drawRect(px - 1, py - 8, 2, 16, col)
  # wheel indicator
  let wheel = mouseWheel()
  if wheel != 0:
    drawRect(px + 12,
      py + (if wheel > 0: -8'f32 else: 4'f32),
      4, 4, rgb(255, 255, 0))

# ---------------------------------------------------------------------------
# gamepad visualiser

proc drawGamepadVis(ox, oy: float32; pad: Gamepad) =
  discard ox
  discard oy
  let connected = pad.connected()
  if not connected:
    igTextDisabled("Gamepad %d: not connected", cint(pad.id))
  else:
    igTextColored(ImVec4(x: 0.4, y: 1, z: 0.4, w: 1),
      "Gamepad %d connected", cint(pad.id))

    # face buttons
    igText("Face: ")
    keyPill("S", pad.held(South))
    keyPill("E", pad.held(East))
    keyPill("W", pad.held(West))
    keyPill("N", pad.held(North))
    igNewLine()

    # shoulders/triggers
    igText("Shoulders: ")
    keyPill("L1", pad.held(L1))
    keyPill("R1", pad.held(R1))
    igNewLine()
    igText("Triggers: ")
    let l2 = pad.axis(LeftTrigger)
    let r2 = pad.axis(RightTrigger)
    igProgressBar(l2, ImVec2(x: 60, y: 0), "L2")
    igSameLine(0, -1)
    igProgressBar(r2, ImVec2(x: 60, y: 0), "R2")

    # sticks
    let lx = pad.axis(LeftX)
    let ly = pad.axis(LeftY)
    let rx = pad.axis(RightX)
    let ry = pad.axis(RightY)
    igText("Left stick:  x=%.2f y=%.2f", lx, ly)
    igText("Right stick: x=%.2f y=%.2f", rx, ry)

    # dpad
    igText("Dpad: ")
    keyPill("^", pad.held(GamepadButton.Up))
    keyPill("v", pad.held(GamepadButton.Down))
    keyPill("<", pad.held(GamepadButton.Left))
    keyPill(">", pad.held(GamepadButton.Right))
    igNewLine()

    # stick visualisation (tiny 2D plot)
    let cursor = igGetCursorScreenPos()
    let sz: float32 = 50
    let dl = igGetWindowDrawList()
    # left stick box
    ImDrawList_AddRect(dl,
      ImVec2(x: cursor.x, y: cursor.y),
      ImVec2(x: cursor.x + sz, y: cursor.y + sz),
      0xFFAAAAAA'u32, 0, 0, 1)
    ImDrawList_AddCircleFilled(dl,
      ImVec2(x: cursor.x + sz * 0.5 + lx * sz * 0.45,
        y: cursor.y + sz * 0.5 + ly * sz * 0.45),
      5, 0xFF44FF44'u32, 12)
    # right stick box
    ImDrawList_AddRect(dl,
      ImVec2(x: cursor.x + sz + 8, y: cursor.y),
      ImVec2(x: cursor.x + sz + 8 + sz, y: cursor.y + sz),
      0xFFAAAAAA'u32, 0, 0, 1)
    ImDrawList_AddCircleFilled(dl,
      ImVec2(x: cursor.x + sz + 8 + sz * 0.5 + rx * sz * 0.45,
        y: cursor.y + sz * 0.5 + ry * sz * 0.45),
      5, 0xFF4444FF'u32, 12)
    igDummy(ImVec2(x: sz * 2 + 8, y: sz + 4))

# ---------------------------------------------------------------------------
# touch visualiser (drawn directly onto the renderer)

proc drawTouchVis() =
  for t in touches():
    if t.held():
      let tx = t.position.x
      let ty = t.position.y
      let pr = t.pressure
      # outer ring
      let col = rgba(80'u8, 200'u8, 255'u8, 200'u8)
      let r = 20 + pr * 20
      drawRectb(tx - r, ty - r, r * 2, r * 2, col)
      # center dot
      drawRect(tx - 4, ty - 4, 8, 8,
        rgba(255'u8, 255'u8, 255'u8, 220'u8))
  # pinch / rotate indicators
  let pinch = pinchDelta()
  let rot = rotationDelta()
  if pinch != 0:
    drawRect(20, 20, 8 + pinch * 200, 8,
      rgb(255, 255, 0))
  if rot != 0:
    drawRect(20, 36, 8 + rot * 2, 8,
      rgb(255, 136, 0))

# ---------------------------------------------------------------------------
# main demo

proc demo(ev: Event) =
  # named action bindings (set up once)
  if ev.init:
    if not render.open(0, 0, area = 0.85):
      app.quit(-1)
    discard window.title("kit.input demo")
    imgui.open()

    # high-level bindings
    # NOT PORTED (Lua): input.bind("quit",       "keyboard(escape)");
    # NOT PORTED (Lua): input.bind("fullscreen", "keyboard(F11)");
    # NOT PORTED (Lua): input.bind("jump",       "keyboard(space) || gamepad(0,south)");
    # NOT PORTED (Lua): input.bind("fire",       "mouse(left) || gamepad(0,east)");
    # NOT PORTED (Lua): input.bind("move_right", "keyboard(right) || keyboard(d)");
    # NOT PORTED (Lua): input.bind("move_left",  "keyboard(left)  || keyboard(a)");
    # NOT PORTED (Lua): input.bind("move_up",    "keyboard(up)    || keyboard(w)");
    # NOT PORTED (Lua): input.bind("move_down",  "keyboard(down)  || keyboard(s)");
    # NOT PORTED (Lua): input.bind("dash",       "keyboard(left shift) || gamepad(0,L1)");
    bindingsReady = true

  let emitPtr = ev.emit
  if emitPtr != nil:
    let e = imgui.event(emitPtr)
    if e != nil:
      if e.`type` == SDL_EVENT_QUIT:
        app.quit(0)

  if ev.tick > 0:
    # high-level actions
    # NOT PORTED (Lua): if(input.action("quit"))       app.quit(0);
    # NOT PORTED (Lua): if(input.action("fullscreen")) window_fullscreen(window_fullscreen(-1)^1);

    # --- render background ---
    render.clear(rgb(10, 10, 20))

    # draw touch points directly on screen (before imgui)
    drawTouchVis()

    # draw mouse crosshair
    drawMouseVis(0, 0)

    # --- imgui panels ---
    imgui.begin()

    # ================================================================
    # KEYBOARD panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 10, y: 10), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 360, y: 400), ImGuiCond_Once)
    discard igBegin("Keyboard", nil, 0)

    section("State (WASD + arrows)")
    igText("held(w): ")
    igSameLine(0, -1)
    keyPill("W", held(W))
    igNewLine()
    igText("held(a): ")
    igSameLine(0, -1)
    keyPill("A", held(A))
    igNewLine()
    igText("held(s): ")
    igSameLine(0, -1)
    keyPill("S", held(S))
    igNewLine()
    igText("held(d): ")
    igSameLine(0, -1)
    keyPill("D", held(D))
    igNewLine()

    section("Transitions")
    label(&("down(space)  : ",
      if pressed(Space): "DOWN" else: "-"))
    label(&("held(space)  : ",
      if held(Space): "HELD" else: "-"))
    label(&("up(space)    : ",
      if released(Space): "UP" else: "-"))
    label(&("tapped(space): ",
      if tapped(Space): "TAPPED" else: "-"))
    label(&("idle(space)  : ",
      if not held(Space) and not released(Space): "idle" else: "-"))

    section("repeat(r, 30 frames)")
    label(&("repeat(r,30) : ",
      if repeated(R, 30): "REPEAT!" else: "-"))

    section("any key")
    label(&("any()        : ",
      if anyKeyPressed(): "YES" else: "no"))

    section("chord")
    label(&("ctrl+z held  : ",
      if held(LeftCtrl) and
          held(Z): "YES" else: "no"))

    igEnd()

    # ================================================================
    # MOUSE panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 380, y: 10), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 280, y: 280), ImGuiCond_Once)
    discard igBegin("Mouse", nil, 0)

    section("Position")
    let mousePos = mousePosition()
    let mouseD = mouseDelta()
    label(&("x=", fmt1(mousePos.x), "  y=", fmt1(mousePos.y)))
    label(&("dx=", fmt2(mouseD.x), " dy=", fmt2(mouseD.y)))
    label(&("wheel=", fmt1(mouseWheel())))

    section("Buttons")
    igText("left  : ")
    igSameLine(0, -1)
    keyPill("L", held(MouseButton.Left))
    igNewLine()
    igText("right : ")
    igSameLine(0, -1)
    keyPill("R", held(MouseButton.Right))
    igNewLine()
    igText("middle: ")
    igSameLine(0, -1)
    keyPill("M", held(Middle))
    igNewLine()

    section("Transitions")
    label(&("down(left)   : ",
      if pressed(MouseButton.Left): "DOWN" else: "-"))
    label(&("up(left)     : ",
      if released(MouseButton.Left): "UP" else: "-"))
    label(&("tapped(left) : ",
      if tapped(MouseButton.Left): "TAPPED" else: "-"))

    section("Cursor shape")
    igText("click buttons 1-8 to change cursor")
    let cursors: array[8, Cursor] = [
      Hidden, Default, Crosshair, Pointer, Text, Move, Progress, Wait]
    var i = 0
    while i < 8:
      var lbl = $i
      if igButton(toCString(lbl), ImVec2(x: 0, y: 0)):
        setMouseCursor(cursors[i])
      igSameLine(0, -1)
      inc i
    igNewLine()

    igEnd()

    # ================================================================
    # GAMEPAD panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 670, y: 10), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 300, y: 320), ImGuiCond_Once)
    discard igBegin("Gamepad", nil, 0)
    drawGamepadVis(0, 0, gamepad(0))
    igEnd()

    # ================================================================
    # TOUCH panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 10, y: 420), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 360, y: 220), ImGuiCond_Once)
    discard igBegin("Touch", nil, 0)

    section("Fingers")
    let ts = touches()
    label(&("count() = ", ts.len))
    for t in ts:
      label(&("finger[", t.id, "]: held=",
        if t.held(): "YES" else: "no",
        "  x=", fmt2(t.position.x),
        " y=", fmt2(t.position.y),
        "  pressure=", fmt2(t.pressure),
        "  tapped=", if t.tapped(): "TAP" else: "-"))

    section("Frame-delta gestures")
    label(&("pinch()     = ", fmt3(pinchDelta())))
    label(&("rotate()    = ", fmt3(rotationDelta()), " deg"))
    var swipeX: float32 = 0
    var swipeY: float32 = 0
    for t in ts:
      if t.id == 0:
        swipeX = t.delta.x
        swipeY = t.delta.y
    label(&("swipe_x(0)  = ", fmt3(swipeX)))
    label(&("swipe_y(0)  = ", fmt3(swipeY)))

    igEnd()

    # ================================================================
    # GESTURE panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 380, y: 300), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 280, y: 200), ImGuiCond_Once)
    discard igBegin("Gesture", nil, 0)

    section("Directional swipes")
    label(&("swipe_up()    : ",
      if swipedUp(): "<<< SWIPE >>>" else: "-"))
    label(&("swipe_down()  : ",
      if swipedDown(): "<<< SWIPE >>>" else: "-"))
    label(&("swipe_left()  : ",
      if swipedLeft(): "<<< SWIPE >>>" else: "-"))
    label(&("swipe_right() : ",
      if swipedRight(): "<<< SWIPE >>>" else: "-"))

    section("Taps")
    label(&("tap(1)        : ",
      if tappedWith(1): "TAP!" else: "-"))
    label(&("tap(2)        : ",
      if tappedWith(2): "TAP!" else: "-"))
    label(&("double_tap(1) : ",
      if doubleTappedWith(1): "DTAP!" else: "-"))

    section("Dollar gesture")
    igText("(hold R to record 'circle', then draw)")
    if held(R):
      discard recordGesture("circle")
    label(&("recognized('circle') = ",
      fmt2(gestureScore("circle"))))

    igEnd()

    # ================================================================
    # INPUT bindings panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 670, y: 340), ImGuiCond_Once,
      ImVec2(x: 0, y: 0))
    igSetNextWindowSize(ImVec2(x: 300, y: 300), ImGuiCond_Once)
    discard igBegin("Input (high-level)", nil, 0)

    section("Bound actions")
    # NOT PORTED (Lua): label("jump        : %s", input.action("jump")       > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("fire        : %s", input.action("fire")       > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("dash        : %s", input.action("dash")       > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("move_right  : %s", input.action("move_right") > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("move_left   : %s", input.action("move_left")  > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("move_up     : %s", input.action("move_up")    > 0 ? "YES" : "no");
    # NOT PORTED (Lua): label("move_down   : %s", input.action("move_down")  > 0 ? "YES" : "no");

    section("Ad-hoc eval")
    # NOT PORTED (Lua): label("eval(\"a && d\")    = %.0f", input.eval("keyboard(a) && keyboard(d)"));
    # NOT PORTED (Lua): label("eval(\"any key\")   = %.0f", input.eval("__any_key()"));

    section("Rebind demo")
    igText("Press 'J' to toggle jump->gamepad only")
    if tapped(J):
      jumpKb = not jumpKb
      # NOT PORTED (Lua): if(jump_kb) input.bind("jump","keyboard(space) || gamepad(0,south)");
      # NOT PORTED (Lua): else        input.bind("jump","gamepad(0,south)");
    label(&("jump binding: ", if jumpKb: "kb+gp" else: "gp only"))

    section("Unbind")
    igText("Press 'U' to unbind all")
    if tapped(U) and not unbound:
      # NOT PORTED (Lua): input.unbind("*");
      unbound = true
    if unbound:
      coloredLabel(1, 0.4, 0.4, "All bindings cleared!")

    igEnd()

    # ================================================================
    # minimal game object: a box moved by bindings
    # ================================================================
    let speed: float32 = 3
    discard speed
    # NOT PORTED (Lua): if(input.action("move_right") > 0) bx += speed;
    # NOT PORTED (Lua): if(input.action("move_left")  > 0) bx -= speed;
    # NOT PORTED (Lua): if(input.action("move_up")    > 0) by -= speed;
    # NOT PORTED (Lua): if(input.action("move_down")  > 0) by += speed;

    # NOT PORTED (Lua): unsigned col = (input.action("jump") > 0) ? color.hex("#ff4") :
    # NOT PORTED (Lua):                (input.action("fire") > 0) ? color.hex("#f44") :
    # NOT PORTED (Lua):                (input.action("dash") > 0) ? color.hex("#4af") :
    # NOT PORTED (Lua):                color.hex("#4f8");
    # NOT PORTED (Lua): draw_rect(bx-16, by-16, 32, 32, col);
    drawRectb(bx - 17, by - 17, 34, 34,
      rgb(255, 255, 255))

    imgui.finish()
    render.present()

  if ev.quit:
    # NOT PORTED (Lua): input.unbind("*");
    imgui.close()

app.main(demo, "07_input.c")
syncio.quit app.run()
