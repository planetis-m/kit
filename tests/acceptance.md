# Wave 1 acceptance matrix

Maintained by `w1-qa`. One row per service member in the API manifest of
`docs/PORTING.md` and per Wave 1 demo. `covering test`, `debug` and `release`
are filled by module owners/QA as tests land; rows for the latest landed or
changed items (`app`, `setHandle`, the nil-pointer APIs, demos) are filled below.

Owners are from the module table in `docs/PORTING.md`. `types` and the
layer-1 services belong to `w1-runtime`; `app` is `w1-runtime` phase C;
`image` and `font` belong to `w1-media`; `kitapi` is reached as `kit.<x>`
through the façade module `kit` (owned by the lead).

## `types` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `types.KiB` | w1-runtime | | | | const = 1024 |
| `types.MiB` | w1-runtime | | | | const = 1024*KiB |
| `types.GiB` | w1-runtime | | | | const = 1024*MiB |
| `types.kitBlack` | w1-runtime | | | | const uint32 |
| `types.kitGray1` | w1-runtime | | | | const uint32 |
| `types.kitGray2` | w1-runtime | | | | const uint32 |
| `types.kitWhite` | w1-runtime | | | | const uint32 |
| `types.kitNavy` | w1-runtime | | | | const uint32 |
| `types.kitPurple` | w1-runtime | | | | const uint32 |
| `types.kitTeal` | w1-runtime | | | | const uint32 |
| `types.kitBrown` | w1-runtime | | | | const uint32 |
| `types.kitBlue` | w1-runtime | | | | const uint32 |
| `types.kitRed` | w1-runtime | | | | const uint32 |
| `types.kitGreen` | w1-runtime | | | | const uint32 |
| `types.kitOrange` | w1-runtime | | | | const uint32 |
| `types.kitCyan` | w1-runtime | | | | const uint32 |
| `types.kitPink` | w1-runtime | | | | const uint32 |
| `types.kitAqua` | w1-runtime | | | | const uint32 |
| `types.kitYellow` | w1-runtime | | | | const uint32 |
| `types.Int2` | w1-runtime | | | | type object x, y: int32 |
| `types.Float2` | w1-runtime | | | | type object x, y: float32 |
| `types.Float2.r` | w1-runtime | | | | template alias for x |
| `types.Float2.g` | w1-runtime | | | | template alias for y |
| `types.Float2.w` | w1-runtime | | | | template alias for x |
| `types.Float2.h` | w1-runtime | | | | template alias for y |
| `types.Float3` | w1-runtime | | | | type object x, y, z: float32 |
| `types.Float3.r` | w1-runtime | | | | template alias for x |
| `types.Float3.g` | w1-runtime | | | | template alias for y |
| `types.Float3.b` | w1-runtime | | | | template alias for z |
| `types.Float3.w` | w1-runtime | | | | template alias for x |
| `types.Float3.h` | w1-runtime | | | | template alias for y |
| `types.Float3.d` | w1-runtime | | | | template alias for z |
| `types.Float4` | w1-runtime | | | | type object x, y, z, w: float32 |
| `types.Float4.r` | w1-runtime | | | | template alias for x |
| `types.Float4.g` | w1-runtime | | | | template alias for y |
| `types.Float4.b` | w1-runtime | | | | template alias for z |
| `types.Float4.a` | w1-runtime | | | | template alias for w |
| `types.Rect` | w1-runtime | | | | type object x, y, w, h: float32 |
| `types.Quat` | w1-runtime | | | | type object x, y, z, w: float32 |
| `types.Uint24` | w1-runtime | | | | type alias uint32 |
| `types.Uint53` | w1-runtime | | | | type alias uint64 |
| `types.Texture` | w1-runtime | | | | distinct uint32 handle |
| `types.Font` | w1-runtime | | | | distinct uint32 handle |
| `types.Sample` | w1-runtime | | | | distinct uint32 handle |
| `types.Speaker` | w1-runtime | | | | distinct uint32 handle |
| `types.uint24Max` | w1-runtime | | | | const Uint24 |
| `types.uint53Max` | w1-runtime | | | | const Uint53 |
| `types.uint24` | w1-runtime | | | | proc uint24(v: uint64): Uint24 |
| `types.uint53` | w1-runtime | | | | proc uint53(v: uint64): Uint53 |
| `types.int2` | w1-runtime | | | | proc int2(x, y: SomeNumber): Int2 |
| `types.float2` | w1-runtime | | | | proc float2(x, y: SomeNumber): Float2 |
| `types.float3` | w1-runtime | | | | proc float3(x, y, z: SomeNumber): Float3 |
| `types.float4` | w1-runtime | | | | proc float4(x, y, z, w: SomeNumber): Float4 |
| `types.rect` | w1-runtime | | | | proc rect(x, y, w, h: SomeNumber): Rect |
| `types.quat` | w1-runtime | | | | proc quat(x, y, z, w: SomeNumber): Quat |

## `asserts` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `asserts.enabled` | w1-runtime | | | | proc enabled(): bool; KIT assert.enabled |
| `asserts.debug` | w1-runtime | | | | proc debug(expr: bool): bool |
| `asserts.release` | w1-runtime | | | | proc release(expr: bool): bool |
| `asserts.breakpoint` | w1-runtime | | | | proc breakpoint() |

## `color` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `color.hex` | w1-runtime | | | | proc hex(s: string): uint32; #rgb/#rgba/#rrggbb/#rrggbbaa |
| `color.hsv` | w1-runtime | | | | proc hsv(h, s, v: float32): uint32 |
| `color.hsva` | w1-runtime | | | | proc hsva(h, s, v, a: float32): uint32 |
| `color.rgb` | w1-runtime | | | | proc rgb(r, g, b: float32): uint32 |
| `color.rgba` | w1-runtime | | | | proc rgba(r, g, b, a: float32): uint32 |
| `color.r` | w1-runtime | | | | proc r(c: uint32): uint8 |
| `color.g` | w1-runtime | | | | proc g(c: uint32): uint8 |
| `color.b` | w1-runtime | | | | proc b(c: uint32): uint8 |
| `color.a` | w1-runtime | | | | proc a(c: uint32): uint8 |

## `palette` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `palette.set` | w1-runtime | | | | proc set(index, color: uint32) |
| `palette.get` | w1-runtime | | | | proc get(index: uint32): uint32 |

## `endian` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `endian.big` | w1-runtime | | | | proc big(): bool |
| `endian.little` | w1-runtime | | | | proc little(): bool |
| `endian.swapf` | w1-runtime | | | | proc swapf(x: float32): float32 |
| `endian.swap16` | w1-runtime | | | | proc swap16(x: uint16): uint16 |
| `endian.swap32` | w1-runtime | | | | proc swap32(x: uint32): uint32 |
| `endian.swap64` | w1-runtime | | | | proc swap64(x: uint64): uint64 |

## `elapsed` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `elapsed.hh` | w1-runtime | | | | proc hh(): float64 |
| `elapsed.mm` | w1-runtime | | | | proc mm(): float64 |
| `elapsed.ss` | w1-runtime | | | | proc ss(): float64 |
| `elapsed.ms` | w1-runtime | | | | proc ms(): float64 |
| `elapsed.us` | w1-runtime | | | | proc us(): uint64 |
| `elapsed.ns` | w1-runtime | | | | proc ns(): uint64 |

## `sleep` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `sleep.ns` | w1-runtime | | | | proc ns(ns: float64) |
| `sleep.us` | w1-runtime | | | | proc us(us: float64) |
| `sleep.ms` | w1-runtime | | | | proc ms(ms: float64) |
| `sleep.ss` | w1-runtime | | | | proc ss(ss: float64) |

## `random` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `random.seed` | w1-runtime | | | | proc seed(n: int) |
| `random.boolean` | w1-runtime | | | | proc boolean(): bool |
| `random.integer` | w1-runtime | | | | proc integer(max: int): int |
| `random.floating` | w1-runtime | | | | proc floating(max: float64): float64 |
| `random.range` | w1-runtime | | | | proc range(min, max: float64): float64 |

## `strings` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `strings.count` | w1-runtime | | | | proc count(s: string; ch: char): int; KIT string.count |
| `strings.match` | w1-runtime | | | | proc match(s, wildcard: string): bool; KIT string.match |
| `strings.matchi` | w1-runtime | | | | proc matchi(s, wildcard: string): bool; KIT string.matchi |
| `strings.hash` | w1-runtime | | | | proc hash(s: string): uint64; KIT kit.hash.h fnv1a |

## `thread` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `thread.ThreadFn` | w1-runtime | | | | type proc (userdata: pointer): cint {.cdecl.} |
| `thread.cores` | w1-runtime | | | | proc cores(): int |
| `thread.yieldCpu` | w1-runtime | | | | proc yieldCpu(); renamed from thread.yield |
| `thread.primary` | w1-runtime | | | | proc primary(): bool |
| `thread.self` | w1-runtime | | | | proc self(): uint64 |
| `thread.create` | w1-runtime | | | | proc create(name: string; fn: ThreadFn; userdata: pointer): uint64 |
| `thread.name` | w1-runtime | | | | proc name(tid: uint64): string |
| `thread.join` | w1-runtime | | | | proc join(tid: uint64): int |

## `timer` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `timer.once` | w1-runtime | | | | proc once(intervalSs: float64; fn: proc () {.nimcall.}) |
| `timer.every` | w1-runtime | | | | proc every(intervalSs: float64; fn: proc () {.nimcall.}) |

## `trace` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `trace.trace` | w1-runtime | | | | proc trace(depth: int): string; "" + GAP if unavailable |

## `dialog` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `dialog.FileSlot` | w1-runtime | | | | type ref object |
| `dialog.FileSlot.path` | w1-runtime | | | | field string; "" when cancelled |
| `dialog.FileSlot.done` | w1-runtime | | | | field bool |
| `dialog.alert` | w1-runtime | | | | proc alert(msg: string) |
| `dialog.fatal` | w1-runtime | | | | proc fatal(msg: string) |
| `dialog.prompt` | w1-runtime | | | | proc prompt(head, body: string; buttons: int; labels: varargs[string]): int |
| `dialog.loadfile` | w1-runtime | | | | proc loadfile(slot: FileSlot) |
| `dialog.savefile` | w1-runtime | | | | proc savefile(slot: FileSlot) |
| `dialog.folder` | w1-runtime | | | | proc folder(slot: FileSlot) |
| `dialog.sdlCheck` | w1-runtime | | | | proc sdlCheck(ok: bool; expr: string); debug only as KIT SDL_CHECK |

## `os` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `os.arg` | w1-runtime | | | | proc arg(keyValue: string): string |
| `os.argc` | w1-runtime | | | | proc argc(): int |
| `os.argv` | w1-runtime | | | | proc argv(index: int): string |
| `os.memory` | w1-runtime | | | | proc memory(): int |
| `os.storage` | w1-runtime | | | | proc storage(): int |
| `os.name` | w1-runtime | | | | proc name(): string |
| `os.browse` | w1-runtime | | | | proc browse(url: string) |
| `os.beep` | w1-runtime | | | | proc beep() |
| `os.die` | w1-runtime | | | | proc die(msg: string) {.noreturn.} |
| `os.log` | w1-runtime | | | | proc log(msg: string); colour bytes 1..7 and ! kept |

## `file` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `file.read` | w1-runtime | | | | proc read(url: string): string; "" on failure |
| `file.write` | w1-runtime | | | | proc write(url: string; data: string): bool |
| `file.exists` | w1-runtime | | | | proc exists(url: string): bool |
| `file.size` | w1-runtime | | | | proc size(url: string): int |

## `archive` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `archive.dir()` | w1-platform | | | | proc dir(): seq[string]; KIT filter NULL |
| `archive.dir(filter)` | w1-platform | | | | proc dir(filter: string): seq[string] |

## `battery` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `battery.time` | w1-platform | | | | proc time(): int |
| `battery.power` | w1-platform | | | | proc power(): int |
| `battery.inuse` | w1-platform | | | | proc inuse(): bool |

## `clipboard` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `clipboard.set` | w1-platform | | | | proc set(contents: string) |
| `clipboard.get` | w1-platform | | | | proc get(): string |
| `clipboard.empty` | w1-platform | | | | proc empty(): bool; KIT inverted SDL_HasClipboardText result |

## `dll` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `dll.load` | w1-platform | tests/tplatform.nim | pass | pass | proc load(file, name: string): nil pointer |
| `dll.unload` | w1-platform | | | | proc unload(file: string) |

## `folder` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `folder.home` | w1-platform | | | | proc home(): string |
| `folder.desktop` | w1-platform | | | | proc desktop(): string |
| `folder.documents` | w1-platform | | | | proc documents(): string |
| `folder.downloads` | w1-platform | | | | proc downloads(): string |
| `folder.music` | w1-platform | | | | proc music(): string |
| `folder.pictures` | w1-platform | | | | proc pictures(): string |
| `folder.shared` | w1-platform | | | | proc shared(): string |
| `folder.savedgames` | w1-platform | | | | proc savedgames(): string |
| `folder.screenshots` | w1-platform | | | | proc screenshots(): string |
| `folder.templates` | w1-platform | | | | proc templates(): string |
| `folder.videos` | w1-platform | | | | proc videos(): string |
| `folder.working` | w1-platform | | | | proc working(): string |
| `folder.install` | w1-platform | | | | proc install(): string |
| `folder.storage` | w1-platform | | | | proc storage(company, appname: string): string |

## `user` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `user.language` | w1-platform | | | | proc language(): string |
| `user.country` | w1-platform | | | | proc country(): string |

## `locale` (w1-platform)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `locale.date` | w1-platform | | | | proc date(): string |
| `locale.time` | w1-platform | | | | proc time(): string |

## `json` (w1-data)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `json.push` | w1-data | | | | proc push(source: string): bool |
| `json.pushf` | w1-data | | | | proc pushf(pathfile: string): bool |
| `json.integer` | w1-data | | | | proc integer(pathkey: string): int |
| `json.floating` | w1-data | | | | proc floating(pathkey: string): float64 |
| `json.str` | w1-data | | | | proc str(pathkey: string): string; renamed from json.string |
| `json.count` | w1-data | | | | proc count(pathkey: string): int |
| `json.node` | w1-data | | | | proc node(pathkey: string): bool; KIT returns node pointer |
| `json.pop` | w1-data | | | | proc pop(): bool |

## `xml` (w1-data)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `xml.push` | w1-data | | | | proc push(source: string): bool |
| `xml.pushf` | w1-data | | | | proc pushf(pathfile: string): bool |
| `xml.integer` | w1-data | | | | proc integer(key: string): int |
| `xml.floating` | w1-data | | | | proc floating(key: string): float64 |
| `xml.str` | w1-data | | | | proc str(key: string): string; renamed from xml.string |
| `xml.count` | w1-data | | | | proc count(key: string): int |
| `xml.pop` | w1-data | | | | proc pop() |

## `language` (w1-data)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `language.load` | w1-data | | | | proc load(file: string): bool; renamed from language.import |
| `language.translate` | w1-data | | | | proc translate(key: string): string |

## `ease` (w1-data)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `ease.ping` | w1-data | | | | proc ping(t01: float32; fn: string): float32 |
| `ease.pong` | w1-data | | | | proc pong(t01: float32; fn: string): float32 |
| `ease.pingpong` | w1-data | | | | proc pingpong(t01: float32; fn1, fn2: string): float32 |
| `ease.pongping` | w1-data | | | | proc pongping(t01: float32; fn1, fn2: string): float32 |

## `audio` (w1-audio)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `audio.open` | w1-audio | | | | proc open(file: string): Sample |
| `audio.duration` | w1-audio | | | | proc duration(s: Sample): int |
| `audio.close` | w1-audio | | | | proc close(s: var Sample) |

## `speaker` (w1-audio)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `speaker.open(position)` | w1-audio | | | | proc open(position: array[3, float32]): Speaker |
| `speaker.open()` | w1-audio | | | | proc open(): Speaker; KIT open(NULL) |
| `speaker.range` | w1-audio | | | | proc range(s: Speaker; minDistance, maxDistance, rollOff: float32): Speaker |
| `speaker.relative` | w1-audio | | | | proc relative(s: Speaker; relativePos: bool): Speaker |
| `speaker.position` | w1-audio | | | | proc position(s: Speaker; p: array[3, float32]): Speaker |
| `speaker.velocity` | w1-audio | | | | proc velocity(s: Speaker; v: array[3, float32]): Speaker |
| `speaker.direction` | w1-audio | | | | proc direction(s: Speaker; d: array[3, float32]): Speaker |
| `speaker.loop` | w1-audio | | | | proc loop(s: Speaker; on: bool): Speaker |
| `speaker.volume` | w1-audio | | | | proc volume(s: Speaker; v: float32): Speaker |
| `speaker.pitch` | w1-audio | | | | proc pitch(s: Speaker; p: float32): Speaker |
| `speaker.play` | w1-audio | | | | proc play(s: Speaker; sample: Sample): Speaker |
| `speaker.pause` | w1-audio | | | | proc pause(s: Speaker): Speaker |
| `speaker.resume` | w1-audio | | | | proc resume(s: Speaker): Speaker |
| `speaker.stop` | w1-audio | | | | proc stop(s: Speaker): Speaker |
| `speaker.playing` | w1-audio | | | | proc playing(s: Speaker): Speaker |
| `speaker.stopped` | w1-audio | | | | proc stopped(s: Speaker): Speaker |
| `speaker.paused` | w1-audio | | | | proc paused(s: Speaker): Speaker |
| `speaker.close` | w1-audio | | | | proc close(s: var Speaker) |

## `listener` (w1-audio)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `listener.volume` | w1-audio | | | | proc volume(v: float32) |
| `listener.position` | w1-audio | | | | proc position(p: array[3, float32]) |
| `listener.velocity` | w1-audio | | | | proc velocity(v: array[3, float32]) |
| `listener.orientation` | w1-audio | | | | proc orientation(normDir, normUp: array[3, float32]) |
| `listener.doppler` | w1-audio | | | | proc doppler(factor, speedOfSound: float32) |
| `listener.model` | w1-audio | | | | proc model(distanceModel: string) |

## `display` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `display.count` | w1-graphics | | | | proc count(): int |
| `display.name` | w1-graphics | | | | proc name(monitor: int): string |
| `display.width` | w1-graphics | | | | proc width(monitor: int): int |
| `display.height` | w1-graphics | | | | proc height(monitor: int): int |
| `display.bpp` | w1-graphics | | | | proc bpp(monitor: int): int |
| `display.hz` | w1-graphics | | | | proc hz(monitor: int): float32 |
| `display.scale` | w1-graphics | | | | proc scale(monitor: int): float32 |
| `display.dpi` | w1-graphics | | | | proc dpi(monitor: int): float32 |
| `display.workarea` | w1-graphics | | | | proc workarea(monitor: int): Float4 |

## `window` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `window.icon` | w1-graphics | | | | proc icon(pngfile: string): string |
| `window.title()` | w1-graphics | | | | proc title(): string |
| `window.title(s)` | w1-graphics | | | | proc title(s: string): string |
| `window.show` | w1-graphics | | | | proc show(on = -1): bool |
| `window.ontop` | w1-graphics | | | | proc ontop(on = -1): bool |
| `window.flash` | w1-graphics | | | | proc flash(on = -1): bool |
| `window.confined` | w1-graphics | | | | proc confined(on = -1): bool |
| `window.decorated` | w1-graphics | | | | proc decorated(on = -1): bool |
| `window.resizable` | w1-graphics | | | | proc resizable(on = -1): bool |
| `window.fullscreen` | w1-graphics | | | | proc fullscreen(on = -1): bool |
| `window.alpha` | w1-graphics | | | | proc alpha(percent = -1'f32): float32 |
| `window.progress` | w1-graphics | | | | proc progress(percent = -1'f32): float32 |
| `window.aspect` | w1-graphics | | | | proc aspect(minRatio = -1'f32; maxRatio = -1'f32): float32 |
| `window.position` | w1-graphics | | | | proc position(x = -1; y = -1): Float2 |
| `window.size` | w1-graphics | | | | proc size(w = 0; h = 0): Float2 |
| `window.maximize` | w1-graphics | | | | proc maximize(sz = -1'f32): float32 |
| `window.handle` | w1-graphics | | | | proc handle(): nil ptr SDL_Window |
| `window.setHandle` | w1-graphics | tests/twindow.nim, demos/run.sh | pass | pass | proc setHandle(w: nil ptr SDL_Window); direct use in demo01_undecorated; twindow covers via render.open |

## `render` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `render.open` | w1-graphics | | | | proc open(w, h: int; area: float32; flags: uint64): bool |
| `render.clear` | w1-graphics | | | | proc clear(color: uint32) |
| `render.vsync` | w1-graphics | | | | proc vsync(mode = -2): int; mode < -1 queries only |
| `render.fps` | w1-graphics | | | | proc fps(): int |
| `render.delta` | w1-graphics | | | | proc delta(): float32 |
| `render.size` | w1-graphics | | | | proc size(): Float2 |
| `render.save` | w1-graphics | | | | proc save(filePng: string): bool |
| `render.present` | w1-graphics | | | | proc present() |
| `render.handle` | w1-graphics | | | | proc handle(): nil ptr SDL_Renderer |
| `render.setHandle` | w1-graphics | tests/twindow.nim, demos/run.sh | pass | pass | proc setHandle(r: nil ptr SDL_Renderer); twindow checks nil and restore; demo01_undecorated sets it |

## `texture` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `texture.open` | w1-graphics | | | | proc open(path: string): Texture |
| `texture.copy` | w1-graphics | tests/ttexture.nim | pass | pass | proc copy(pixels: nil pointer; w, h, n: int): Texture |
| `texture.handle` | w1-graphics | tests/ttexture.nim | pass | pass | proc handle(t: Texture): nil pointer |
| `texture.width` | w1-graphics | | | | proc width(t: Texture): int |
| `texture.height` | w1-graphics | | | | proc height(t: Texture): int |
| `texture.close` | w1-graphics | | | | proc close(t: var Texture) |

## `image` (w1-media)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `image.open` | w1-media | tests/timage.nim | pass | pass | proc open(path: string; w, h, n: var int): nil pointer |
| `image.close` | w1-media | tests/timage.nim | pass | pass | proc close(pixels: var nil pointer) |

## `font` (w1-media)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `font.open` | w1-media | | | | proc open(ptsize: float32; files: string): Font |
| `font.size` | w1-media | | | | proc size(f: Font; size = 0'f32): float32 |
| `font.bold` | w1-media | | | | proc bold(f: Font; on = -1): bool |
| `font.italic` | w1-media | | | | proc italic(f: Font; on = -1): bool |
| `font.strike` | w1-media | | | | proc strike(f: Font; on = -1): bool |
| `font.underline` | w1-media | | | | proc underline(f: Font; on = -1): bool |
| `font.outline` | w1-media | | | | proc outline(f: Font; outline = -1): int |
| `font.spacing` | w1-media | | | | proc spacing(f: Font; spacing = 0.5'f32): int; sets integral values only |
| `font.align` | w1-media | | | | proc align(f: Font; mode = ""): char |
| `font.direction` | w1-media | | | | proc direction(f: Font; mode = ""): char |
| `font.hinting` | w1-media | | | | proc hinting(f: Font; mode = ""): char |
| `font.bake` | w1-media | | | | proc bake(f: Font; quality03: int; fg, bg: uint32; width: int; s: string): nil ptr SDL_Surface |
| `font.handle` | w1-media | | | | proc handle(f: Font): ptr TTF_Font |
| `font.close` | w1-media | | | | proc close(f: var Font) |

## `webcam` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `webcam.count` | w1-graphics | | | | proc count(): int |
| `webcam.capture` | w1-graphics | | | | proc capture(camid: int): Texture |
| `webcam.close` | w1-graphics | | | | proc close(camid: var int) |

## `kitapi` (w1-graphics)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `kitapi.version` | w1-graphics | | | | proc version(): string; reached as kit.version |
| `kitapi.backends` | w1-graphics | | | | proc backends(): string |
| `kitapi.loop` | w1-graphics | | | | proc loop(pumps: bool): bool |

## `input` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `input.pumpEvent` | w1-input | | | | proc pumpEvent(e: ptr SDL_Event) |
| `input.nextFrame` | w1-input | | | | proc nextFrame() |

## `keyboard` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `keyboard.get` | w1-input | | | | proc get(vk: string): float32 |
| `keyboard.up` | w1-input | | | | proc up(vk: string): float32 |
| `keyboard.down` | w1-input | | | | proc down(vk: string): float32 |
| `keyboard.idle` | w1-input | | | | proc idle(vk: string): float32 |
| `keyboard.held` | w1-input | | | | proc held(vk: string): float32 |
| `keyboard.tapped` | w1-input | | | | proc tapped(vk: string): float32 |
| `keyboard.repeat` | w1-input | | | | proc repeat(vk: string; delayFrames: int): float32 |
| `keyboard.any` | w1-input | | | | proc any(): float32 |

## `mouse` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `mouse.get` | w1-input | | | | proc get(vk: string): float32 |
| `mouse.up` | w1-input | | | | proc up(vk: string): float32 |
| `mouse.down` | w1-input | | | | proc down(vk: string): float32 |
| `mouse.idle` | w1-input | | | | proc idle(vk: string): float32 |
| `mouse.held` | w1-input | | | | proc held(vk: string): float32 |
| `mouse.tapped` | w1-input | | | | proc tapped(vk: string): float32 |
| `mouse.repeat` | w1-input | | | | proc repeat(vk: string; delayFrames: int): float32 |
| `mouse.any` | w1-input | | | | proc any(): float32 |
| `mouse.delta` | w1-input | | | | proc delta(vk: string): float32 |
| `mouse.cursor` | w1-input | | | | proc cursor(shape = -1): int |

## `gamepad` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `gamepad.get` | w1-input | | | | proc get(gid: int; vk: string): float32 |
| `gamepad.up` | w1-input | | | | proc up(gid: int; vk: string): float32 |
| `gamepad.down` | w1-input | | | | proc down(gid: int; vk: string): float32 |
| `gamepad.idle` | w1-input | | | | proc idle(gid: int; vk: string): float32 |
| `gamepad.held` | w1-input | | | | proc held(gid: int; vk: string): float32 |
| `gamepad.tapped` | w1-input | | | | proc tapped(gid: int; vk: string): float32 |
| `gamepad.repeat` | w1-input | | | | proc repeat(gid: int; vk: string; delayFrames: int): float32 |
| `gamepad.any` | w1-input | | | | proc any(gid: int): float32 |
| `gamepad.delta` | w1-input | | | | proc delta(gid: int; vk: string): float32 |
| `gamepad.connected` | w1-input | | | | proc connected(gid: int): float32 |

## `rumble` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `rumble.device` | w1-input | | | | proc device(amount01: float32; ms: int): bool |
| `rumble.motors` | w1-input | | | | proc motors(gid: int; lo01, hi01: float32; ms: int): bool |
| `rumble.triggers` | w1-input | | | | proc triggers(gid: int; left01, right01: float32; ms: int): bool |

## `touch` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `touch.count` | w1-input | | | | proc count(): int |
| `touch.x` | w1-input | | | | proc x(id: int): float32 |
| `touch.y` | w1-input | | | | proc y(id: int): float32 |
| `touch.pressure` | w1-input | | | | proc pressure(id: int): float32 |
| `touch.deltaX` | w1-input | | | | proc deltaX(id: int): float32 |
| `touch.deltaY` | w1-input | | | | proc deltaY(id: int): float32 |
| `touch.down` | w1-input | | | | proc down(id: int): float32 |
| `touch.up` | w1-input | | | | proc up(id: int): float32 |
| `touch.held` | w1-input | | | | proc held(id: int): float32 |
| `touch.tapped` | w1-input | | | | proc tapped(id: int): float32 |
| `touch.any` | w1-input | | | | proc any(): float32 |
| `touch.swipeX` | w1-input | | | | proc swipeX(id: int): float32 |
| `touch.swipeY` | w1-input | | | | proc swipeY(id: int): float32 |
| `touch.pinch` | w1-input | | | | proc pinch(): float32 |
| `touch.rotate` | w1-input | | | | proc rotate(): float32 |

## `gesture` (w1-input)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `gesture.record` | w1-input | | | | proc record(name: string): bool |
| `gesture.save` | w1-input | | | | proc save(file: string): bool |
| `gesture.load` | w1-input | | | | proc load(file: string): bool |
| `gesture.recognized` | w1-input | | | | proc recognized(name: string): float32 |
| `gesture.swipeUp` | w1-input | | | | proc swipeUp(): float32 |
| `gesture.swipeDown` | w1-input | | | | proc swipeDown(): float32 |
| `gesture.swipeLeft` | w1-input | | | | proc swipeLeft(): float32 |
| `gesture.swipeRight` | w1-input | | | | proc swipeRight(): float32 |
| `gesture.tap` | w1-input | | | | proc tap(fingers: int): float32 |
| `gesture.doubleTap` | w1-input | | | | proc doubleTap(fingers: int): float32 |

## `app` (w1-runtime)

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `app.Event` | w1-runtime | tests/tapp.nim | pass | pass | type object; phase C |
| `app.Event.frame` | w1-runtime | tests/tapp.nim | pass | pass | field uint64; frame checked on init/tick |
| `app.Event.init` | w1-runtime | tests/tapp.nim | pass | pass | field bool; init event flag |
| `app.Event.quit` | w1-runtime | tests/tapp.nim | pass | pass | field bool; quit event flag |
| `app.Event.step` | w1-runtime | tests/tapp.nim | pass | pass | field float32; fixed-step delta or 0 |
| `app.Event.tick` | w1-runtime | tests/tapp.nim | pass | pass | field float32; variable-rate delta or 0 |
| `app.Event.emit` | w1-runtime | tests/tapp.nim | pass | pass | field nil ptr SDL_Event |
| `app.Event.kind` | w1-runtime | tests/tapp.nim | pass | pass | field uint32; KIT field type or emit.type |
| `app.EntryPoint` | w1-runtime | tests/tapp.nim | pass | pass | type proc (ev: Event) {.nimcall.} |
| `app.main` | w1-runtime | tests/tapp.nim, demos/run.sh | pass | pass | proc main(fn: EntryPoint; name: string); sort and --main selection tested |
| `app.run` | w1-runtime | tests/tapp.nim, demos/run.sh | pass | pass | proc run(hints = ""): int; hints and SDL main callbacks tested |
| `app.quit` | w1-runtime | tests/tapp.nim, demos/run.sh | pass | pass | proc quit(rc: int) |
| `app.reload` | w1-runtime | tests/tapp.nim, demos/run.sh | pass | pass | proc reload(); compiled in tapp/demo00_entrypoints; exec path not triggered |
| `app.event` | w1-runtime | tests/tapp.nim | pass | pass | proc event(): Event; returns final quit event |

## Wave 1 demos

| Item | Owner | Covering test | Debug | Release | Notes |
|---|---|---|---|---|---|
| `demos/demo00_entrypoints.nim` | w1-demos | demos/run.sh | pass | pass | KIT `00_entrypoints.c`; multiple `main` entrypoints, app lifecycle, blocking loop and event loop variants. |
| `demos/demo01_empty.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_empty.c`; basic window + clear color. |
| `demos/demo01_loop.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_loop.c`; window + animated color fade using elapsed time. |
| `demos/demo01_tray.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_tray.c`; system tray icon and menu (SDL tray API). Run with `SDL_ASSERT=always_ignore` for dummy video. |
| `demos/demo01_triangle.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_triangle.c`; rendered geometry via `mesh.nim` in transparent window. |
| `demos/demo01_undecorated.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_undecorated.c`; borderless/resizable window, custom titlebar, hit testing, `setHandle`. |
| `demos/demo01_vsync.nim` | w1-demos | demos/run.sh | pass | pass | KIT `01_vsync.c`; vsync modes, FPS measurement, raw SDL rendering and key handling. |
| `demos/demo02_list.nim` | w1-demos | demos/run.sh | pass | pass | KIT `02_list.c`; title storage enumeration via `archive.dir`. |
| `demos/demo03_audio.nim` | w1-demos | demos/run.sh | pass | pass | KIT `03_audio.c`; sample load/play loop with speaker/listener and `demos/art/tada.wav`. |
| `demos/demo04_webcam.nim` | w1-demos | demos/run.sh | pass | pass | KIT `04_webcam.c`; webcam capture texture rendered via `mesh.nim`. |
| `demos/demo08_font.nim` | w1-demos | demos/run.sh | pass | pass | KIT `08_font.c`; TTF rendering, styles, alignment, direction, hinting, baking, keydown handler. |

### Demo service and raw SDL usage

Extracted from the KIT `demos/*.c` sources (and `demos/_mesh.h` where
included); the Nimony ports are `demos/demoNN_*.nim` with the same services.
"Raw SDL/TTF" lists direct calls, types and constants; KIT service calls are
qualified by service module.

#### `00_entrypoints`

- Services: `app.quit`, `app.reload`, `render.open`, `render.clear`, `render.present`, `color.hex`, `keyboard.down`, `keyboard.held`, `kit.loop`; commented-out `dialog.prompt`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.tick`, `ev.quit`
- Raw SDL/TTF: `SDL_EVENT_QUIT` constant (no direct SDL calls)

#### `01_empty`

- Services: `app.quit`, `render.open`, `render.clear`, `render.present`; Event fields: `ev.init`, `ev.tick`, `ev.type`
- Raw SDL/TTF: `SDL_EVENT_QUIT` constant (no direct SDL calls)

#### `01_loop`

- Services: `app.quit`, `render.open`, `render.clear`, `render.present`, `elapsed.ss`, `color.rgb`; Event fields: `ev.init`, `ev.tick`, `ev.type`
- Raw SDL/TTF: `SDL_sin`, `SDL_PI_D`; `SDL_EVENT_QUIT` constant

#### `01_tray`

- Services: `app.quit`, `dialog.alert`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.quit`
- Raw SDL/TTF: `SDL_LoadPNG`, `SDL_CreateTray`, `SDL_DestroySurface`, `SDL_CreateTrayMenu`, `SDL_CreateTraySubmenu`, `SDL_InsertTrayEntryAt`, `SDL_SetTrayEntryChecked`, `SDL_SetTrayEntryCallback`, `SDL_DestroyTray`, `SDL_PushEvent`; Types/constants: `SDL_Surface`, `SDL_Tray`, `SDL_TrayMenu`, `SDL_TrayEntry`, `SDL_TRAYENTRY_CHECKBOX`, `SDL_TRAYENTRY_SUBMENU`, `SDL_TRAYENTRY_BUTTON`, `SDL_EVENT_QUIT`

#### `01_triangle`

- Services: `app.quit`, `render.open`, `render.clear`, `render.present`, `window.title`, `window.fullscreen` (called as free `window_fullscreen`), `color.hex`, `keyboard.down`, `keyboard.held`, `types.float2`, `types.float4`; `mesh.clear`, `mesh.vertex`, `mesh.push` from `demos/_mesh.h`; commented-out `dialog.prompt`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.tick`
- Raw SDL/TTF: `SDL_EVENT_QUIT`, `SDL_EVENT_KEY_DOWN` constants; Via `_mesh.h`: `SDL_RenderGeometry`, `SDL_Vertex`, `render.handle`, `texture.handle`

#### `01_undecorated`

- Services: `app.quit`, `display.width`, `display.height`, `window.maximize`, `window.handle`, `render.handle`, `window.setHandle`, `render.setHandle`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.emit->button.*`, `ev.tick`
- Raw SDL/TTF: `SDL_CreateWindowAndRenderer`, `SDL_SetWindowHitTest`, `SDL_GetWindowSize`, `SDL_PointInRect`, `SDL_SetRenderDrawColor`, `SDL_RenderClear`, `SDL_RenderFillRect`, `SDL_RenderPresent`; Types/constants: `SDL_Window`, `SDL_Renderer`, `SDL_Rect`, `SDL_FRect`, `SDL_Point`, `SDL_HITTEST_RESIZE_*`, `SDL_HITTEST_DRAGGABLE`, `SDL_HITTEST_NORMAL`, `SDL_WINDOW_BORDERLESS`, `SDL_WINDOW_RESIZABLE`, `SDL_EVENT_QUIT`, `SDL_EVENT_MOUSE_BUTTON_DOWN`, `SDL_BUTTON_LEFT`

#### `01_vsync`

- Services: `app.quit`, `render.open`, `render.handle`, `window.handle`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.emit->key.key`, `ev.tick`
- Raw SDL/TTF: `SDL_Log`, `SDL_GetRendererName`, `SDL_SetRenderVSync`, `SDL_GetRenderVSync`, `SDL_GetError`, `SDL_GetPerformanceCounter`, `SDL_GetPerformanceFrequency`, `SDL_GetWindowFlags`, `SDL_SetWindowFullscreen`, `SDL_SetRenderDrawColor`, `SDL_RenderClear`, `SDL_RenderFillRect`, `SDL_RenderPresent`; Types/constants: `SDL_WindowFlags`, `SDL_FRect`, `SDL_EVENT_QUIT`, `SDL_EVENT_KEY_DOWN`, `SDL_WINDOW_FULLSCREEN`, `SDLK_ESCAPE`, `SDLK_V`, `SDLK_F`

#### `02_list`

- Services: `archive.dir` (filter `os.argv(1)` or `"*"`), `os.argc`, `os.argv`, `app.quit`; Uses KIT `array_(char*)`/`array_count` container (port uses `seq[string]`); no event fields used
- Raw SDL/TTF: none

#### `03_audio`

- Services: `audio.open`, `audio.close`, `listener.position`, `speaker.open`, `speaker.play`, `speaker.playing`, `speaker.position`, `speaker.close`, `elapsed.ss`, `sleep.ms`, `os.arg`, `os.die`, `app.quit`; uses `sin`/`cos` math, `printf` (port: `std/math`, `std/syncio`), fixture `demos/art/tada.wav`; event parameter unused
- Raw SDL/TTF: none

#### `04_webcam`

- Services: `app.quit`, `render.open`, `render.clear`, `render.present`, `webcam.capture` (called as free `webcam_capture`), `color.hex`, `types.float2`, `types.float4`; `mesh.clear`, `mesh.vertex`, `mesh.quad`, `mesh.push` from `demos/_mesh.h`; Event fields: `ev.init`, `ev.emit`, `ev.emit->type`, `ev.tick`
- Raw SDL/TTF: `SDL_EVENT_QUIT` constant; Via `_mesh.h`: `SDL_RenderGeometry`, `SDL_Vertex`, `render.handle`, `texture.handle`

#### `08_font`

- Services: `app.quit`, `color.rgba`, `color.r`, `color.g`, `color.b`, `color.a`, `font.open`, `font.bake`, `font.handle`, `font.close`, `os.arg`, `os.die`, free `font_size`/`font_bold`/`font_italic`/`font_strike`/`font_underline`/`font_outline`/`font_spacing`/`font_align`/`font_direction`/`font_hinting` (port calls `font.*`); uses `__argc`/`__argv` directly, not `kit.loop`
- Raw SDL/TTF: `SDL_CreateWindow`, `SDL_CreateRenderer`, `SDL_SetRenderVSync`, `SDL_CreateTextureFromSurface`, `SDL_RenderClear`, `SDL_RenderPresent`, `SDL_RenderTexture`, `SDL_SetRenderDrawColor`, `SDL_DestroySurface`, `SDL_DestroyTexture`, `SDL_PollEvent`, `SDL_GetError`, `SDL_Log`, `SDL_Quit`; `TTF_CreateRendererTextEngine`, `TTF_CreateText`, `TTF_DrawRendererText`, `TTF_GetTextSize`, `TTF_SetTextColor`, `TTF_GetTextPosition`, `TTF_SetTextPosition`, `TTF_GetFontHeight`, `TTF_DestroyText`, `TTF_DestroyRendererTextEngine`, `TTF_Quit`; Types/constants: `SDL_Window`, `SDL_Renderer`, `SDL_Rect`, `SDL_FRect`, `SDL_Surface`, `SDL_Event`, `SDL_EVENT_QUIT`, `SDL_EVENT_KEY_DOWN`, `SDLK_ESCAPE`, `SDLK_A`, `SDLK_B`, `SDLK_I`, `SDLK_S`, `SDLK_U`, `SDLK_O`, `SDLK_DOWN`, `SDLK_UP`, `SDLK_H`, `SDLK_R`, `SDLK_COMMA`, `SDLK_PERIOD`; commented-out `SDL_ConvertEventToRenderCoordinates`

## Harness notes

- `sh tests/run.sh [test ...]` runs each selected `tests/t*.nim` in debug
  and release with the dummy SDL video/audio drivers, using
  `nimcache/qa` and `nimcache/qa-rel`. A run passes on exit 0 with final
  line `ok`; a final line `skip: <reason>` is reported as `skip`.
- Failing runs keep full logs in `nimcache/qa/logs/<test>-<mode>.log`.
- `tools/kitref/build.sh` builds the patched KIT C reference and
  `build/kitref/probe` from `tools/kitref/probe.c`; it prints the no-op
  SDL3_ttf shim note when linking.
- `tests/diff/compare.sh` builds/runs `tools/kitref/probe.c` and the
  Nimony twin `tests/diff/probe.nim`, drops probe lines listed in
  `tests/diff/known.txt` from both outputs, reports how many were skipped,
  and diffs the rest. Two accepted JSON bracket-path differences reflect
  KIT-on-Linux glibc `strsep`.
