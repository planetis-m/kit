## Raw SDL3 video bindings that `sdl_core` lacks: displays and display modes,
## window calls, renderer calls beyond clear/present, textures, surfaces,
## image loading, cameras and the desktop tray. C names are kept;
## declarations come from the installed SDL3 headers.

import kit/ffi/sdl_core
import kit/ffi/sdl_input

const SdlHeader = "<SDL3/SDL.h>"

type
  SDL_DisplayMode* {.bycopy, importc: "SDL_DisplayMode", header: SdlHeader.} =
    object
      displayID*: SDL_DisplayID
      format*: SDL_PixelFormat
      w*, h*: cint
      pixel_density*: float32
      refresh_rate*: float32
      refresh_rate_numerator*, refresh_rate_denominator*: cint
      internal*: nil pointer

  SDL_FlashOperation* {.importc: "SDL_FlashOperation", header: SdlHeader.} = uint32
  SDL_ProgressState* {.importc: "SDL_ProgressState", header: SdlHeader.} = int32
  SDL_HitTestResult* {.importc: "SDL_HitTestResult", header: SdlHeader.} = uint32
  SDL_BlendMode* {.importc: "SDL_BlendMode", header: SdlHeader.} = uint32

# GAP: the hit-test callback's `const SDL_Point *` parameter uses
# SDL_ConstPoint rather than ptr SDL_Point, because Nimony emits a non-const
# pointer in function-pointer parameter types;
# https://github.com/planetis-m/nimony-bugs-llms/issues/932
  SDL_ConstPoint* {.importc: "const SDL_Point*", header: SdlHeader.} = ptr object
  SDL_HitTest* = proc (win: ptr SDL_Window; area: SDL_ConstPoint;
    data: nil pointer): SDL_HitTestResult {.cdecl.}

  SDL_TextureAccess* {.importc: "SDL_TextureAccess", header: SdlHeader.} = uint32
  SDL_RendererLogicalPresentation* {.importc: "SDL_RendererLogicalPresentation",
    header: SdlHeader.} = uint32

  SDL_Vertex* {.bycopy, importc: "SDL_Vertex", header: SdlHeader.} = object
    position*: SDL_FPoint
    color*: SDL_FColor
    tex_coord*: SDL_FPoint

  SDL_Colorspace* {.importc: "SDL_Colorspace", header: SdlHeader.} = uint32
  SDL_CameraID* {.importc: "SDL_CameraID", header: SdlHeader.} = uint32
  SDL_Camera* {.importc: "SDL_Camera", header: SdlHeader.} = object
  SDL_CameraSpec* {.bycopy, importc: "SDL_CameraSpec", header: SdlHeader.} =
    object
      format*: SDL_PixelFormat
      colorspace*: SDL_Colorspace
      width*, height*: cint
      framerate_numerator*, framerate_denominator*: cint
  SDL_CameraSpecPtr = nil ptr SDL_CameraSpec

  SDL_Tray* {.importc: "SDL_Tray", header: SdlHeader.} = object
  SDL_TrayMenu* {.importc: "SDL_TrayMenu", header: SdlHeader.} = object
  SDL_TrayEntry* {.importc: "SDL_TrayEntry", header: SdlHeader.} = object
  SDL_TrayEntryFlags* {.importc: "SDL_TrayEntryFlags",
    header: SdlHeader.} = uint32
  SDL_TrayCallback* = proc (userdata: nil pointer;
    entry: ptr SDL_TrayEntry) {.cdecl.}

const
  SDL_FLASH_CANCEL* = 0'u32
  SDL_FLASH_BRIEFLY* = 1'u32
  SDL_FLASH_UNTIL_FOCUSED* = 2'u32

  SDL_PROGRESS_STATE_INVALID* = -1'i32
  SDL_PROGRESS_STATE_NONE* = 0'i32
  SDL_PROGRESS_STATE_INDETERMINATE* = 1'i32
  SDL_PROGRESS_STATE_NORMAL* = 2'i32
  SDL_PROGRESS_STATE_PAUSED* = 3'i32
  SDL_PROGRESS_STATE_ERROR* = 4'i32

  SDL_HITTEST_NORMAL* = 0'u32
  SDL_HITTEST_DRAGGABLE* = 1'u32
  SDL_HITTEST_RESIZE_TOPLEFT* = 2'u32
  SDL_HITTEST_RESIZE_TOP* = 3'u32
  SDL_HITTEST_RESIZE_TOPRIGHT* = 4'u32
  SDL_HITTEST_RESIZE_RIGHT* = 5'u32
  SDL_HITTEST_RESIZE_BOTTOMRIGHT* = 6'u32
  SDL_HITTEST_RESIZE_BOTTOM* = 7'u32
  SDL_HITTEST_RESIZE_BOTTOMLEFT* = 8'u32
  SDL_HITTEST_RESIZE_LEFT* = 9'u32

  SDL_TEXTUREACCESS_STATIC* = 0'u32
  SDL_TEXTUREACCESS_STREAMING* = 1'u32
  SDL_TEXTUREACCESS_TARGET* = 2'u32

  SDL_LOGICAL_PRESENTATION_DISABLED* = 0'u32
  SDL_LOGICAL_PRESENTATION_STRETCH* = 1'u32
  SDL_LOGICAL_PRESENTATION_LETTERBOX* = 2'u32
  SDL_LOGICAL_PRESENTATION_OVERSCAN* = 3'u32
  SDL_LOGICAL_PRESENTATION_INTEGER_SCALE* = 4'u32

  SDL_RENDERER_VSYNC_DISABLED* = 0'i32
  SDL_RENDERER_VSYNC_ADAPTIVE* = -1'i32

  SDL_TRAYENTRY_BUTTON* = 0x00000001'u32
  SDL_TRAYENTRY_CHECKBOX* = 0x00000002'u32
  SDL_TRAYENTRY_SUBMENU* = 0x00000004'u32
  SDL_TRAYENTRY_DISABLED* = 0x80000000'u32
  SDL_TRAYENTRY_CHECKED* = 0x40000000'u32

  SDL_BLENDMODE_NONE* = 0x00000000'u32
  SDL_BLENDMODE_BLEND* = 0x00000001'u32
  SDL_BLENDMODE_BLEND_PREMULTIPLIED* = 0x00000010'u32
  SDL_BLENDMODE_ADD* = 0x00000002'u32
  SDL_BLENDMODE_ADD_PREMULTIPLIED* = 0x00000020'u32
  SDL_BLENDMODE_MOD* = 0x00000004'u32
  SDL_BLENDMODE_MUL* = 0x00000008'u32
  SDL_BLENDMODE_INVALID* = 0x7FFFFFFF'u32

  SDL_WINDOWPOS_UNDEFINED* = 0x1FFF0000'i32
  SDL_WINDOWPOS_CENTERED* = 0x2FFF0000'i32

proc SDL_WINDOWPOS_UNDEFINED_DISPLAY*(display: SDL_DisplayID): cint {.inline.} =
  result = cint(0x1FFF0000 or uint32(display))

proc SDL_WINDOWPOS_CENTERED_DISPLAY*(display: SDL_DisplayID): cint {.inline.} =
  result = cint(0x2FFF0000 or uint32(display))

# Version
proc SDL_GetVersion*(): cint {.importc, header: SdlHeader, cdecl.}

# Displays
proc SDL_GetDisplays*(count: ptr cint): nil ptr SDL_DisplayID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetPrimaryDisplay*(): SDL_DisplayID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDisplayName*(displayID: SDL_DisplayID): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDesktopDisplayMode*(displayID: SDL_DisplayID):
    nil ptr SDL_DisplayMode {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentDisplayMode*(display: SDL_DisplayID): nil ptr SDL_DisplayMode
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDisplayForWindow*(window: nil ptr SDL_Window): SDL_DisplayID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDisplayContentScale*(displayID: SDL_DisplayID): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDisplayUsableBounds*(displayID: SDL_DisplayID;
    rect: ptr SDL_Rect): bool {.importc, header: SdlHeader, cdecl.}

# Windows
proc SDL_CreateWindow*(title: cstring; w, h: cint; flags: SDL_WindowFlags):
    nil ptr SDL_Window {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowFlags*(window: nil ptr SDL_Window): SDL_WindowFlags
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowTitle*(window: nil ptr SDL_Window; title: cstring): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowTitle*(window: nil ptr SDL_Window): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowIcon*(window: nil ptr SDL_Window;
    icon: nil ptr SDL_Surface): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowOpacity*(window: nil ptr SDL_Window; opacity: float32): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowOpacity*(window: nil ptr SDL_Window): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_FlashWindow*(window: nil ptr SDL_Window;
    operation: SDL_FlashOperation): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowProgressState*(window: nil ptr SDL_Window;
    state: SDL_ProgressState): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowProgressState*(window: nil ptr SDL_Window):
    SDL_ProgressState {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowProgressValue*(window: nil ptr SDL_Window;
    value: float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowProgressValue*(window: nil ptr SDL_Window): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowAspectRatio*(window: nil ptr SDL_Window;
    min_aspect, max_aspect: float32): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowAspectRatio*(window: nil ptr SDL_Window;
    min_aspect, max_aspect: ptr float32): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowPosition*(window: nil ptr SDL_Window; x, y: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowPosition*(window: nil ptr SDL_Window; x, y: ptr cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowSize*(window: nil ptr SDL_Window; w, h: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowMinimumSize*(window: nil ptr SDL_Window;
    min_w, min_h: cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowMinimumSize*(window: nil ptr SDL_Window;
    w, h: ptr cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowMaximumSize*(window: nil ptr SDL_Window;
    max_w, max_h: cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowMaximumSize*(window: nil ptr SDL_Window;
    w, h: ptr cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_MaximizeWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_MinimizeWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RestoreWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RaiseWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SyncWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ShowWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_HideWindow*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowFullscreen*(window: nil ptr SDL_Window;
    fullscreen: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowAlwaysOnTop*(window: nil ptr SDL_Window;
    on_top: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowBordered*(window: nil ptr SDL_Window;
    bordered: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowResizable*(window: nil ptr SDL_Window;
    resizable: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowMouseGrab*(window: nil ptr SDL_Window;
    grabbed: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowMouseGrab*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowPixelDensity*(window: nil ptr SDL_Window): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowDisplayScale*(window: nil ptr SDL_Window): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowHitTest*(window: nil ptr SDL_Window; callback: nil SDL_HitTest;
    callback_data: nil pointer): bool {.importc, header: SdlHeader, cdecl.}

# Renderers
proc SDL_CreateRenderer*(window: nil ptr SDL_Window;
    name: nil cstring): nil ptr SDL_Renderer
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRendererName*(renderer: nil ptr SDL_Renderer): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderVSync*(renderer: nil ptr SDL_Renderer; vsync: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderVSync*(renderer: nil ptr SDL_Renderer;
    vsync: ptr cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderLogicalPresentation*(renderer: nil ptr SDL_Renderer;
    w, h: cint; mode: SDL_RendererLogicalPresentation): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderLogicalPresentation*(renderer: nil ptr SDL_Renderer;
    w, h: ptr cint; mode: ptr SDL_RendererLogicalPresentation): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderScale*(renderer: nil ptr SDL_Renderer;
    scaleX, scaleY: float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderScale*(renderer: nil ptr SDL_Renderer;
    scaleX, scaleY: ptr float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderDrawColor*(renderer: nil ptr SDL_Renderer;
    r, g, b, a: ptr uint8): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderDrawColorFloat*(renderer: nil ptr SDL_Renderer;
    r, g, b, a: float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderDrawColorFloat*(renderer: nil ptr SDL_Renderer;
    r, g, b, a: ptr float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderDrawBlendMode*(renderer: nil ptr SDL_Renderer;
    blendMode: SDL_BlendMode): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderDrawBlendMode*(renderer: nil ptr SDL_Renderer;
    blendMode: ptr SDL_BlendMode): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRenderOutputSize*(renderer: nil ptr SDL_Renderer;
    w, h: ptr cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentRenderOutputSize*(renderer: nil ptr SDL_Renderer;
    w, h: ptr cint): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderReadPixels*(renderer: nil ptr SDL_Renderer;
    rect: nil ptr SDL_Rect): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderFillRect*(renderer: nil ptr SDL_Renderer;
    rect: ptr SDL_FRect): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderFillRects*(renderer: nil ptr SDL_Renderer;
    rects: ptr SDL_FRect; count: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderRect*(renderer: nil ptr SDL_Renderer;
    rect: ptr SDL_FRect): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderRects*(renderer: nil ptr SDL_Renderer;
    rects: ptr SDL_FRect; count: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderLine*(renderer: nil ptr SDL_Renderer;
    x1, y1, x2, y2: float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderLines*(renderer: nil ptr SDL_Renderer;
    points: ptr SDL_FPoint; count: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderPoint*(renderer: nil ptr SDL_Renderer;
    x, y: float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderPoints*(renderer: nil ptr SDL_Renderer;
    points: ptr SDL_FPoint; count: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderTexture*(renderer: nil ptr SDL_Renderer;
    texture: nil ptr SDL_Texture; srcrect, dstrect: nil ptr SDL_FRect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderGeometry*(renderer: nil ptr SDL_Renderer;
    texture: nil ptr SDL_Texture; vertices: ptr SDL_Vertex;
    num_vertices: cint; indices: nil ptr cint; num_indices: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderDebugText*(renderer: nil ptr SDL_Renderer;
    x, y: float32; str: cstring): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_ConvertEventToRenderCoordinates*(renderer: nil ptr SDL_Renderer;
    event: ptr SDL_Event): bool {.importc, header: SdlHeader, cdecl.}

# Rects. The procs with a body are inline functions in SDL's header, so they
# have no symbol to link against.
proc SDL_PointInRect*(p: ptr SDL_Point; r: ptr SDL_Rect): bool =
  result = p.x >= r.x and p.x < r.x + r.w and p.y >= r.y and p.y < r.y + r.h
proc SDL_RectEmpty*(r: ptr SDL_Rect): bool =
  result = r.w <= 0 or r.h <= 0
proc SDL_RectsEqual*(a, b: ptr SDL_Rect): bool =
  result = a.x == b.x and a.y == b.y and a.w == b.w and a.h == b.h
proc SDL_HasRectIntersection*(a, b: ptr SDL_Rect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectIntersection*(a, b: ptr SDL_Rect; result: ptr SDL_Rect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectUnion*(a, b: ptr SDL_Rect; result: ptr SDL_Rect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectEnclosingPoints*(points: ptr SDL_Point; count: cint;
    clip: nil ptr SDL_Rect; result: ptr SDL_Rect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PointInRectFloat*(p: ptr SDL_FPoint; r: ptr SDL_FRect): bool =
  result = p.x >= r.x and p.x <= r.x + r.w and p.y >= r.y and p.y <= r.y + r.h
proc SDL_RectEmptyFloat*(r: ptr SDL_FRect): bool =
  result = r.w < 0 or r.h < 0
proc SDL_RectsEqualFloat*(a, b: ptr SDL_FRect): bool =
  const Epsilon = 1.1920928955078125e-07'f32   # SDL_FLT_EPSILON
  result = abs(a.x - b.x) <= Epsilon and abs(a.y - b.y) <= Epsilon and
    abs(a.w - b.w) <= Epsilon and abs(a.h - b.h) <= Epsilon
proc SDL_HasRectIntersectionFloat*(a, b: ptr SDL_FRect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectIntersectionFloat*(a, b: ptr SDL_FRect;
    result: ptr SDL_FRect): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectUnionFloat*(a, b: ptr SDL_FRect; result: ptr SDL_FRect): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetRectEnclosingPointsFloat*(points: ptr SDL_FPoint; count: cint;
    clip: nil ptr SDL_FRect; result: ptr SDL_FRect): bool
  {.importc, header: SdlHeader, cdecl.}

# Textures
proc SDL_CreateTexture*(renderer: nil ptr SDL_Renderer;
    format: SDL_PixelFormat; access: SDL_TextureAccess; w, h: cint):
    nil ptr SDL_Texture {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateTextureFromSurface*(renderer: nil ptr SDL_Renderer;
    surface: nil ptr SDL_Surface): nil ptr SDL_Texture
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTextureSize*(texture: nil ptr SDL_Texture;
    w, h: ptr float32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_LockTexture*(texture: nil ptr SDL_Texture; rect: nil ptr SDL_Rect;
    pixels: ptr pointer; pitch: ptr cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_UnlockTexture*(texture: nil ptr SDL_Texture)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTextureBlendMode*(texture: nil ptr SDL_Texture;
    blendMode: SDL_BlendMode): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyTexture*(texture: nil ptr SDL_Texture)
  {.importc, header: SdlHeader, cdecl.}

# Surfaces
proc SDL_CreateSurface*(width, height: cint;
    format: SDL_PixelFormat): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateSurfaceFrom*(width, height: cint; format: SDL_PixelFormat;
    pixels: nil pointer; pitch: cint): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_AddSurfaceAlternateImage*(surface, image: nil ptr SDL_Surface): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ConvertSurface*(surface: nil ptr SDL_Surface;
    format: SDL_PixelFormat): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_LoadPNG*(file: cstring): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_LoadBMP*(file: cstring): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}

# Cameras
proc SDL_GetCameras*(count: ptr cint): nil ptr SDL_CameraID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCameraSupportedFormats*(instance_id: SDL_CameraID;
    count: ptr cint): ptr UncheckedArray[SDL_CameraSpecPtr]
  {.importc, header: SdlHeader, cdecl.}
proc SDL_OpenCamera*(instance_id: SDL_CameraID;
    spec: nil ptr SDL_CameraSpec): nil ptr SDL_Camera
  {.importc, header: SdlHeader, cdecl.}
proc SDL_AcquireCameraFrame*(camera: nil ptr SDL_Camera;
    timestampNS: ptr uint64): nil ptr SDL_Surface
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseCameraFrame*(camera: nil ptr SDL_Camera;
    frame: nil ptr SDL_Surface) {.importc, header: SdlHeader, cdecl.}
proc SDL_CloseCamera*(camera: nil ptr SDL_Camera)
  {.importc, header: SdlHeader, cdecl.}

# Tray
proc SDL_CreateTray*(icon: nil ptr SDL_Surface;
    tooltip: cstring): nil ptr SDL_Tray
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayIcon*(tray: nil ptr SDL_Tray;
    icon: nil ptr SDL_Surface) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayTooltip*(tray: nil ptr SDL_Tray; tooltip: cstring)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyTray*(tray: nil ptr SDL_Tray)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateTrayMenu*(tray: nil ptr SDL_Tray): nil ptr SDL_TrayMenu
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateTraySubmenu*(entry: nil ptr SDL_TrayEntry):
    nil ptr SDL_TrayMenu {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayMenu*(tray: nil ptr SDL_Tray): nil ptr SDL_TrayMenu
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTraySubmenu*(entry: nil ptr SDL_TrayEntry): nil ptr SDL_TrayMenu
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayEntryParent*(entry: nil ptr SDL_TrayEntry):
    nil ptr SDL_TrayMenu {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayMenuParentEntry*(menu: nil ptr SDL_TrayMenu):
    nil ptr SDL_TrayEntry {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayMenuParentTray*(menu: nil ptr SDL_TrayMenu):
    nil ptr SDL_Tray {.importc, header: SdlHeader, cdecl.}
proc SDL_InsertTrayEntryAt*(menu: nil ptr SDL_TrayMenu; pos: cint;
    label: cstring; flags: SDL_TrayEntryFlags): nil ptr SDL_TrayEntry
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayEntryLabel*(entry: nil ptr SDL_TrayEntry; label: cstring)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayEntryLabel*(entry: nil ptr SDL_TrayEntry): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayEntryChecked*(entry: nil ptr SDL_TrayEntry; checked: bool)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayEntryChecked*(entry: nil ptr SDL_TrayEntry): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayEntryEnabled*(entry: nil ptr SDL_TrayEntry; enabled: bool)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTrayEntryEnabled*(entry: nil ptr SDL_TrayEntry): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetTrayEntryCallback*(entry: nil ptr SDL_TrayEntry;
    callback: nil SDL_TrayCallback; userdata: nil pointer)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ClickTrayEntry*(entry: nil ptr SDL_TrayEntry)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_UpdateTrays*() {.importc, header: SdlHeader, cdecl.}
