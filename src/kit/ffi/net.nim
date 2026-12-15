## Raw SDL3_net binding: only the version query used by `kit.backends()`.

{.passL: "-lSDL3_net".}

const NetHeader = "<SDL3_net/SDL_net.h>"

proc NET_Version*(): cint {.importc, header: NetHeader, cdecl.}
