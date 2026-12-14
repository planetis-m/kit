# demo that displays keyboard, mouse, gamepad, touch and high-level input bindings.
# @todo: showcase rumble api
# - rlyeh, public domain

import std/[syncio, strutils]
import kit

{.feature: "assumeSync".}

var bindingsReady = false
var jumpKb = 1
var unbound = 0
var bx = 400.0'f32
var by = 500.0'f32

# ---------------------------------------------------------------------------
# tiny colored rectangle helper

proc drawRect(x, y, w, h: float32; col: uint32) =
  discard SDL_SetRenderDrawColor(render.handle(), color.r(col), color.g(col),
    color.b(col), color.a(col))
  var r = SDL_FRect(x: x, y: y, w: w, h: h)
  discard SDL_RenderFillRect(render.handle(), addr r)

proc drawRectb(x, y, w, h: float32; col: uint32) =
  discard SDL_SetRenderDrawColor(render.handle(), color.r(col), color.g(col),
    color.b(col), color.a(col))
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
  var buf = s
  igText("%s", toCString(buf))

proc coloredLabel(r, g, b: float32; s: string) =
  var buf = s
  igTextColored(ImVec4(x: r, y: g, z: b, w: 1.0'f32), "%s", toCString(buf))

# ---------------------------------------------------------------------------
# section helpers

proc section(title: string) =
  igSeparator()
  var t = title
  igTextColored(ImVec4(x: 1.0'f32, y: 0.8'f32, z: 0.2'f32, w: 1.0'f32),
    "[ %s ]", toCString(t))

# ---------------------------------------------------------------------------
# key indicator: a small colored pill per key

proc keyPill(labelStr: string; val: float32) =
  let col = if val > 0.0'f32: color.hex("#4f8") else: color.hex("#444")
  let cr = float32(color.r(col)) / 255.0'f32
  let cg = float32(color.g(col)) / 255.0'f32
  let cb = float32(color.b(col)) / 255.0'f32
  igPushStyleColor_Vec4(ImGuiCol_Button,
    ImVec4(x: cr, y: cg, z: cb, w: 0.9'f32))
  igPushStyleColor_Vec4(ImGuiCol_ButtonHovered,
    ImVec4(x: cr, y: cg, z: cb, w: 1.0'f32))
  igPushStyleColor_Vec4(ImGuiCol_ButtonActive,
    ImVec4(x: cr, y: cg, z: cb, w: 1.0'f32))
  var labelBuf = labelStr
  discard igButton(toCString(labelBuf), ImVec2(x: 0.0'f32, y: 0.0'f32))
  igPopStyleColor(3)
  igSameLine(0.0'f32, -1.0'f32)

# ---------------------------------------------------------------------------
# draw the mouse cursor visualisation

proc drawMouseVis(ox, oy: float32) =
  discard ox
  discard oy
  let mx = mouse.get("x")
  let my = mouse.get("y")
  # crosshair at mouse position
  let col = if mouse.held("left") > 0.0'f32: color.hex("#f84")
    elif mouse.held("right") > 0.0'f32: color.hex("#48f")
    else: color.hex("#fff")
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowSize(window.handle(), addr w, addr h)
  let px = mx # already raw pixels
  let py = my
  drawRect(px - 8.0'f32, py - 1.0'f32, 16.0'f32, 2.0'f32, col)
  drawRect(px - 1.0'f32, py - 8.0'f32, 2.0'f32, 16.0'f32, col)
  # wheel indicator
  let wheel = mouse.get("wheel")
  if wheel != 0.0'f32:
    drawRect(px + 12.0'f32,
      py + (if wheel > 0.0'f32: -8.0'f32 else: 4.0'f32),
      4.0'f32, 4.0'f32, color.hex("#ff0"))

# ---------------------------------------------------------------------------
# gamepad visualiser

proc drawGamepadVis(ox, oy: float32; gid: int) =
  discard ox
  discard oy
  let connected = gamepad.connected(gid)
  if connected == 0.0'f32:
    igTextDisabled("Gamepad %d: not connected", cint(gid))
  else:
    igTextColored(ImVec4(x: 0.4'f32, y: 1.0'f32, z: 0.4'f32, w: 1.0'f32),
      "Gamepad %d connected", cint(gid))

    # face buttons
    igText("Face: ")
    keyPill("S", gamepad.held(gid, "south"))
    keyPill("E", gamepad.held(gid, "east"))
    keyPill("W", gamepad.held(gid, "west"))
    keyPill("N", gamepad.held(gid, "north"))
    igNewLine()

    # shoulders/triggers
    igText("Shoulders: ")
    keyPill("L1", gamepad.held(gid, "L1"))
    keyPill("R1", gamepad.held(gid, "R1"))
    igNewLine()
    igText("Triggers: ")
    let l2 = gamepad.get(gid, "L2")
    let r2 = gamepad.get(gid, "R2")
    igProgressBar(l2, ImVec2(x: 60.0'f32, y: 0.0'f32), "L2")
    igSameLine(0.0'f32, -1.0'f32)
    igProgressBar(r2, ImVec2(x: 60.0'f32, y: 0.0'f32), "R2")

    # sticks
    let lx = gamepad.get(gid, "lx")
    let ly = gamepad.get(gid, "ly")
    let rx = gamepad.get(gid, "rx")
    let ry = gamepad.get(gid, "ry")
    igText("Left stick:  x=%.2f y=%.2f", lx, ly)
    igText("Right stick: x=%.2f y=%.2f", rx, ry)

    # dpad
    igText("Dpad: ")
    keyPill("^", gamepad.held(gid, "^"))
    keyPill("v", gamepad.held(gid, "v"))
    keyPill("<", gamepad.held(gid, "<"))
    keyPill(">", gamepad.held(gid, ">"))
    igNewLine()

    # stick visualisation (tiny 2D plot)
    let cursor = igGetCursorScreenPos()
    let sz = 50.0'f32
    let dl = igGetWindowDrawList()
    # left stick box
    ImDrawList_AddRect(dl,
      ImVec2(x: cursor.x, y: cursor.y),
      ImVec2(x: cursor.x + sz, y: cursor.y + sz),
      0xFFAAAAAA'u32, 0.0'f32, 0, 1.0'f32)
    ImDrawList_AddCircleFilled(dl,
      ImVec2(x: cursor.x + sz * 0.5'f32 + lx * sz * 0.45'f32,
        y: cursor.y + sz * 0.5'f32 + ly * sz * 0.45'f32),
      5.0'f32, 0xFF44FF44'u32, 12)
    # right stick box
    ImDrawList_AddRect(dl,
      ImVec2(x: cursor.x + sz + 8.0'f32, y: cursor.y),
      ImVec2(x: cursor.x + sz + 8.0'f32 + sz, y: cursor.y + sz),
      0xFFAAAAAA'u32, 0.0'f32, 0, 1.0'f32)
    ImDrawList_AddCircleFilled(dl,
      ImVec2(x: cursor.x + sz + 8.0'f32 + sz * 0.5'f32 + rx * sz * 0.45'f32,
        y: cursor.y + sz * 0.5'f32 + ry * sz * 0.45'f32),
      5.0'f32, 0xFF4444FF'u32, 12)
    igDummy(ImVec2(x: sz * 2.0'f32 + 8.0'f32, y: sz + 4.0'f32))

# ---------------------------------------------------------------------------
# touch visualiser (drawn directly onto the renderer)

proc drawTouchVis() =
  let n = touch.count()
  var i = 0
  while i < n and i < 10:
    if touch.held(i) > 0.0'f32:
      let tx = touch.x(i)
      let ty = touch.y(i)
      let pr = touch.pressure(i)
      # outer ring
      let col = color.rgba(80.0'f32, 200.0'f32, 255.0'f32, 200.0'f32)
      let r = 20.0'f32 + pr * 20.0'f32
      drawRectb(tx - r, ty - r, r * 2.0'f32, r * 2.0'f32, col)
      # center dot
      drawRect(tx - 4.0'f32, ty - 4.0'f32, 8.0'f32, 8.0'f32,
        color.rgba(255.0'f32, 255.0'f32, 255.0'f32, 220.0'f32))
    inc i
  # pinch / rotate indicators
  let pinch = touch.pinch()
  let rot = touch.rotate()
  if pinch != 0.0'f32:
    drawRect(20.0'f32, 20.0'f32, 8.0'f32 + pinch * 200.0'f32, 8.0'f32,
      color.hex("#ff0"))
  if rot != 0.0'f32:
    drawRect(20.0'f32, 36.0'f32, 8.0'f32 + rot * 2.0'f32, 8.0'f32,
      color.hex("#f80"))

# ---------------------------------------------------------------------------
# main demo

proc demo(ev: Event) =
  # named action bindings (set up once)
  if ev.init:
    if not render.open(0, 0, 0.85'f32, 0'u64):
      app.quit(-1)
    discard window.title("kit.input demo")
    discard imgui.open()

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

  if ev.tick > 0.0'f32:
    # high-level actions
    # NOT PORTED (Lua): if(input.action("quit"))       app.quit(0);
    # NOT PORTED (Lua): if(input.action("fullscreen")) window_fullscreen(window_fullscreen(-1)^1);

    # --- render background ---
    render.clear(color.hex("#0a0a14"))

    # draw touch points directly on screen (before imgui)
    drawTouchVis()

    # draw mouse crosshair
    drawMouseVis(0.0'f32, 0.0'f32)

    # --- imgui panels ---
    imgui.begin()

    # ================================================================
    # KEYBOARD panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 10.0'f32, y: 10.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 360.0'f32, y: 400.0'f32), ImGuiCond_Once)
    discard igBegin("Keyboard", nil, 0)

    section("State (WASD + arrows)")
    igText("held(w): ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("W", keyboard.held("w"))
    igNewLine()
    igText("held(a): ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("A", keyboard.held("a"))
    igNewLine()
    igText("held(s): ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("S", keyboard.held("s"))
    igNewLine()
    igText("held(d): ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("D", keyboard.held("d"))
    igNewLine()

    section("Transitions")
    label(&("down(space)  : ",
      if keyboard.down("space") > 0.0'f32: "DOWN" else: "-"))
    label(&("held(space)  : ",
      if keyboard.held("space") > 0.0'f32: "HELD" else: "-"))
    label(&("up(space)    : ",
      if keyboard.up("space") > 0.0'f32: "UP" else: "-"))
    label(&("tapped(space): ",
      if keyboard.tapped("space") > 0.0'f32: "TAPPED" else: "-"))
    label(&("idle(space)  : ",
      if keyboard.idle("space") > 0.0'f32: "idle" else: "-"))

    section("repeat(r, 30 frames)")
    label(&("repeat(r,30) : ",
      if keyboard.repeat("r", 30) > 0.0'f32: "REPEAT!" else: "-"))

    section("any key")
    label(&("any()        : ",
      if keyboard.any() > 0.0'f32: "YES" else: "no"))

    section("chord")
    label(&("ctrl+z held  : ",
      if keyboard.held("left ctrl") > 0.0'f32 and
          keyboard.held("z") > 0.0'f32: "YES" else: "no"))

    igEnd()

    # ================================================================
    # MOUSE panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 380.0'f32, y: 10.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 280.0'f32, y: 280.0'f32), ImGuiCond_Once)
    discard igBegin("Mouse", nil, 0)

    section("Position")
    label(&("x=", fmt1(mouse.get("x")), "  y=", fmt1(mouse.get("y"))))
    label(&("dx=", fmt2(mouse.delta("x")), " dy=", fmt2(mouse.delta("y"))))
    label(&("wheel=", fmt1(mouse.get("wheel"))))

    section("Buttons")
    igText("left  : ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("L", mouse.held("left"))
    igNewLine()
    igText("right : ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("R", mouse.held("right"))
    igNewLine()
    igText("middle: ")
    igSameLine(0.0'f32, -1.0'f32)
    keyPill("M", mouse.held("middle"))
    igNewLine()

    section("Transitions")
    label(&("down(left)   : ",
      if mouse.down("left") > 0.0'f32: "DOWN" else: "-"))
    label(&("up(left)     : ",
      if mouse.up("left") > 0.0'f32: "UP" else: "-"))
    label(&("tapped(left) : ",
      if mouse.tapped("left") > 0.0'f32: "TAPPED" else: "-"))

    section("Cursor shape")
    igText("click buttons 1-8 to change cursor")
    var i = 0
    while i < 8:
      var lbl = $i
      if igButton(toCString(lbl), ImVec2(x: 0.0'f32, y: 0.0'f32)):
        discard mouse.cursor(i)
      igSameLine(0.0'f32, -1.0'f32)
      inc i
    igNewLine()

    igEnd()

    # ================================================================
    # GAMEPAD panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 670.0'f32, y: 10.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 300.0'f32, y: 320.0'f32), ImGuiCond_Once)
    discard igBegin("Gamepad", nil, 0)
    drawGamepadVis(0.0'f32, 0.0'f32, 0)
    igEnd()

    # ================================================================
    # TOUCH panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 10.0'f32, y: 420.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 360.0'f32, y: 220.0'f32), ImGuiCond_Once)
    discard igBegin("Touch", nil, 0)

    section("Fingers")
    label(&("count() = ", touch.count()))
    for finger in 0 ..< 4:
      label(&("finger[", finger, "]: held=",
        if touch.held(finger) > 0.0'f32: "YES" else: "no",
        "  x=", fmt2(touch.x(finger)),
        " y=", fmt2(touch.y(finger)),
        "  pressure=", fmt2(touch.pressure(finger)),
        "  tapped=", if touch.tapped(finger) > 0.0'f32: "TAP" else: "-"))

    section("Frame-delta gestures")
    label(&("pinch()     = ", fmt3(touch.pinch())))
    label(&("rotate()    = ", fmt3(touch.rotate()), " deg"))
    label(&("swipe_x(0)  = ", fmt3(touch.swipeX(0))))
    label(&("swipe_y(0)  = ", fmt3(touch.swipeY(0))))

    igEnd()

    # ================================================================
    # GESTURE panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 380.0'f32, y: 300.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 280.0'f32, y: 200.0'f32), ImGuiCond_Once)
    discard igBegin("Gesture", nil, 0)

    section("Directional swipes")
    label(&("swipe_up()    : ",
      if gesture.swipeUp() > 0.0'f32: "<<< SWIPE >>>" else: "-"))
    label(&("swipe_down()  : ",
      if gesture.swipeDown() > 0.0'f32: "<<< SWIPE >>>" else: "-"))
    label(&("swipe_left()  : ",
      if gesture.swipeLeft() > 0.0'f32: "<<< SWIPE >>>" else: "-"))
    label(&("swipe_right() : ",
      if gesture.swipeRight() > 0.0'f32: "<<< SWIPE >>>" else: "-"))

    section("Taps")
    label(&("tap(1)        : ",
      if gesture.tap(1) > 0.0'f32: "TAP!" else: "-"))
    label(&("tap(2)        : ",
      if gesture.tap(2) > 0.0'f32: "TAP!" else: "-"))
    label(&("double_tap(1) : ",
      if gesture.doubleTap(1) > 0.0'f32: "DTAP!" else: "-"))

    section("Dollar gesture")
    igText("(hold R to record 'circle', then draw)")
    if keyboard.held("r") > 0.0'f32:
      discard gesture.record("circle")
    label(&("recognized('circle') = ",
      fmt2(gesture.recognized("circle"))))

    igEnd()

    # ================================================================
    # INPUT bindings panel
    # ================================================================
    igSetNextWindowPos(ImVec2(x: 670.0'f32, y: 340.0'f32), ImGuiCond_Once,
      ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSetNextWindowSize(ImVec2(x: 300.0'f32, y: 300.0'f32), ImGuiCond_Once)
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
    if keyboard.tapped("j") > 0.0'f32:
      jumpKb = if jumpKb != 0: 0 else: 1
      # NOT PORTED (Lua): if(jump_kb) input.bind("jump","keyboard(space) || gamepad(0,south)");
      # NOT PORTED (Lua): else        input.bind("jump","gamepad(0,south)");
    label(&("jump binding: ", if jumpKb != 0: "kb+gp" else: "gp only"))

    section("Unbind")
    igText("Press 'U' to unbind all")
    if keyboard.tapped("u") > 0.0'f32 and unbound == 0:
      # NOT PORTED (Lua): input.unbind("*");
      unbound = 1
    if unbound != 0:
      coloredLabel(1.0'f32, 0.4'f32, 0.4'f32, "All bindings cleared!")

    igEnd()

    # ================================================================
    # minimal game object: a box moved by bindings
    # ================================================================
    let speed = 3.0'f32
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
    drawRectb(bx - 17.0'f32, by - 17.0'f32, 34.0'f32, 34.0'f32,
      color.hex("#fff"))

    imgui.finish()
    render.present()

  if ev.quit:
    # NOT PORTED (Lua): input.unbind("*");
    discard imgui.close()

app.main(demo, "07_input.c")
syncio.quit app.run()
