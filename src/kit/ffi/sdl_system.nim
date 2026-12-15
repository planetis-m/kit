## Raw SDL3 bindings for the platform services: title storage and path
## globbing, power, clipboard, shared objects, user folders, base path,
## current directory, preferred locales and date/time locale preferences.

import kit/ffi/sdl_core

const SdlHeader = "<SDL3/SDL.h>"

# Storage and path globbing
type
  SDL_Storage* {.importc: "SDL_Storage", header: SdlHeader,
    incompleteStruct.} = object
  StoragePtr* = nil ptr SDL_Storage
  SDL_PropertiesID* {.importc: "SDL_PropertiesID", header: SdlHeader.} = uint32
  SDL_GlobFlags* {.importc: "SDL_GlobFlags", header: SdlHeader.} = uint32
  GlobResults* = nil ptr UncheckedArray[ptr cchar]

const SDL_GLOB_CASEINSENSITIVE* = 0x00000001'u32

proc SDL_OpenTitleStorage*(overridePath: nil cstring; props: SDL_PropertiesID):
    StoragePtr {.importc, header: SdlHeader, cdecl.}
proc SDL_GlobStorageDirectory*(storage: StoragePtr; path: cstring;
    pattern: nil cstring; flags: SDL_GlobFlags; count: nil ptr cint):
    GlobResults {.importc, header: SdlHeader, cdecl.}
proc SDL_GetStoragePathInfo*(storage: StoragePtr; path: cstring;
    info: ptr SDL_PathInfo): bool {.importc, header: SdlHeader, cdecl.}

# Power
type
  SDL_PowerState* {.importc: "SDL_PowerState", header: SdlHeader.} = cint

const
  SDL_POWERSTATE_ERROR* = -1'i32
  SDL_POWERSTATE_UNKNOWN* = 0'i32
  SDL_POWERSTATE_ON_BATTERY* = 1'i32
  SDL_POWERSTATE_NO_BATTERY* = 2'i32
  SDL_POWERSTATE_CHARGING* = 3'i32
  SDL_POWERSTATE_CHARGED* = 4'i32

proc SDL_GetPowerInfo*(seconds: nil ptr cint; percent: nil ptr cint):
    SDL_PowerState {.importc, header: SdlHeader, cdecl.}

# Clipboard
proc SDL_SetClipboardText*(contents: cstring): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetClipboardText*(): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_HasClipboardText*(): bool {.importc, header: SdlHeader, cdecl.}

# Shared objects
type
  SDL_SharedObject* {.importc: "SDL_SharedObject", header: SdlHeader,
    incompleteStruct.} = object
  SharedObjectPtr* = nil ptr SDL_SharedObject

proc SDL_LoadObject*(sofile: cstring): SharedObjectPtr
  {.importc, header: SdlHeader, cdecl.}
proc SDL_LoadFunction*(handle: SharedObjectPtr; name: cstring): nil pointer
  {.importc, header: SdlHeader, cdecl.}
proc SDL_UnloadObject*(handle: SharedObjectPtr)
  {.importc, header: SdlHeader, cdecl.}

# User folders, base path and current directory
type
  SDL_Folder* {.importc: "SDL_Folder", header: SdlHeader.} = uint32

const
  SDL_FOLDER_HOME* = 0'u32
  SDL_FOLDER_DESKTOP* = 1'u32
  SDL_FOLDER_DOCUMENTS* = 2'u32
  SDL_FOLDER_DOWNLOADS* = 3'u32
  SDL_FOLDER_MUSIC* = 4'u32
  SDL_FOLDER_PICTURES* = 5'u32
  SDL_FOLDER_PUBLICSHARE* = 6'u32
  SDL_FOLDER_SAVEDGAMES* = 7'u32
  SDL_FOLDER_SCREENSHOTS* = 8'u32
  SDL_FOLDER_TEMPLATES* = 9'u32
  SDL_FOLDER_VIDEOS* = 10'u32

proc SDL_GetUserFolder*(folder: SDL_Folder): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetBasePath*(): nil cstring {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentDirectory*(): nil cstring
  {.importc, header: SdlHeader, cdecl.}

# Preferred locales
type
  SDL_Locale* {.bycopy, importc: "SDL_Locale", header: SdlHeader.} = object
    language*: nil cstring
    country*: nil cstring
  LocalePtr* = nil ptr SDL_Locale
  LocaleList* = nil ptr UncheckedArray[LocalePtr]

proc SDL_GetPreferredLocales*(count: nil ptr cint): LocaleList
  {.importc, header: SdlHeader, cdecl.}

# Date and time locale preferences
type
  SDL_DateFormat* {.importc: "SDL_DateFormat", header: SdlHeader.} = uint32
  SDL_TimeFormat* {.importc: "SDL_TimeFormat", header: SdlHeader.} = uint32

const
  SDL_DATE_FORMAT_YYYYMMDD* = 0'u32
  SDL_DATE_FORMAT_DDMMYYYY* = 1'u32
  SDL_DATE_FORMAT_MMDDYYYY* = 2'u32
  SDL_TIME_FORMAT_24HR* = 0'u32
  SDL_TIME_FORMAT_12HR* = 1'u32

proc SDL_GetDateTimeLocalePreferences*(dateFormat: ptr SDL_DateFormat;
    timeFormat: ptr SDL_TimeFormat): bool
  {.importc, header: SdlHeader, cdecl.}
