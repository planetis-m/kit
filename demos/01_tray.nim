import std/syncio
import kit

{.feature: "assumeSync".}

# checkbox toggle callback
var checkboxState = 0

proc onTrayToggle(userdata: nil pointer; entry: ptr SDL_TrayEntry) {.cdecl.} =
  discard userdata
  checkboxState = if checkboxState == 0: 1 else: 0
  SDL_SetTrayEntryChecked(entry, checkboxState != 0)

# quit callback
proc onTrayQuit(userdata: nil pointer; entry: ptr SDL_TrayEntry) {.cdecl.} =
  discard userdata
  discard entry
  var e = default(SDL_Event)
  e.`type` = SDL_EVENT_QUIT
  discard SDL_PushEvent(addr e)

var tray: nil ptr SDL_Tray = nil

proc demo(ev: Event) =
  # initialize
  if ev.init:
    # load an icon image
    let icon = SDL_LoadPNG("demos/art/tray.png") # simple PNG for portability
    if icon == nil:
      app.quit(-1)

    # create tray
    let trayLocal = SDL_CreateTray(icon, "Kit Tray Demo")

    # we can free the surface after creating the tray
    if icon != nil:
      SDL_DestroySurface(icon)

    # create options tree
    let menu = SDL_CreateTrayMenu(trayLocal)
    let checkEntry = SDL_InsertTrayEntryAt(menu, -1, "Enable feature",
      SDL_TRAYENTRY_CHECKBOX)
    let submenuEntry = SDL_InsertTrayEntryAt(menu, -1, "Options",
      SDL_TRAYENTRY_SUBMENU)
    let submenu = SDL_CreateTraySubmenu(submenuEntry)
    let subItem1 = SDL_InsertTrayEntryAt(submenu, -1, "Sub option A",
      SDL_TRAYENTRY_BUTTON)
    let subItem2 = SDL_InsertTrayEntryAt(submenu, -1, "Sub option B",
      SDL_TRAYENTRY_BUTTON)
    let quitEntry = SDL_InsertTrayEntryAt(menu, -1, "Quit",
      SDL_TRAYENTRY_BUTTON)

    # state
    SDL_SetTrayEntryChecked(checkEntry, checkboxState != 0)
    SDL_SetTrayEntryCallback(checkEntry, onTrayToggle, nil)

    # mandatory callback
    SDL_SetTrayEntryCallback(quitEntry, onTrayQuit, nil)
    # secondary callbacks
    SDL_SetTrayEntryCallback(subItem1, onTrayToggle, nil)
    SDL_SetTrayEntryCallback(subItem2, onTrayToggle, nil)

    dialog.alert("A tray icon was placed in the system taskbar")

  # event handler
  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      app.quit(0)

  # cleanup
  if ev.quit:
    # KIT bug: the `tray` local in the init block shadows the file-static
    # `tray`, so the created tray is leaked and this destroys NULL.
    SDL_DestroyTray(tray)

app.main(demo, "01_tray.c")
syncio.quit app.run()
