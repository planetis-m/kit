# Task card: w6-input-enums (input identifiers as enums)

You are `w6-input-enums`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Names and service access* (its new "Closed sets of names are enums" bullet
is your rule) and the `input`/`keyboard`/`mouse`/`gamepad` entries of the API
manifest (*Layer 3 services*), which are the frozen contract. Then read the
skills `nim-api-design`, `nim-style-guide`, `nim-testing` and
`nimony-porting`.

## Problem

`keyboard`, `mouse` and `gamepad` take KIT's `vk: string` names
(`keyboard.down("F11")`, `mouse.get("x")`, `gamepad.held(0, "south")`),
looked up at run time by `inputKeyIndex`/`mouseIndex`/`gamepadIndex`. A typo
silently returns 0. Replace the strings with the enums in the manifest.

## Deliverable

1. In `src/kit/input.nim`, export the three enums exactly as the manifest
   gives them:
   - All three are `{.pure.}` enums with unprefixed PascalCase values (see
     `docs/STYLE.md` and `nim-style-guide`), written unqualified at call
     sites: `keyboard.down(Escape)`, `mouse.held(Left)`. Several names are
     shared (`Left`, `Right`, `Up`, `Down`, `X`, `Back`); Nimony resolves
     them from the parameter type (the lead checked), so qualify only where
     nothing gives the type (`let k = Key.Left`, `for k in Key`).
   - `Key`: generate it from `/usr/include/SDL3/SDL_scancode.h` (SDL 3.4,
     the version we link). One value per `SDL_SCANCODE_*` except `UNKNOWN`,
     `RESERVED` and `COUNT`, with explicit ordinals equal to the C values
     (the enum has holes; Nimony accepts that, the lead checked). Name =
     the C suffix in PascalCase: split words at `_` and inside run-together
     English words (`LEFTBRACKET` → `LeftBracket`, `CAPSLOCK` → `CapsLock`,
     `PAGEUP` → `PageUp`, `NONUSBACKSLASH` → `NonUsBackslash`, `VOLUMEUP`
     → `VolumeUp`), spell modifier prefixes out (`LCTRL` → `LeftCtrl`,
     `RGUI` → `RightGui`), `KP_` → `Kp` (`KP_ENTER` → `KpEnter`, `KP_1` →
     `Kp1`), `F11` → `F11`. The top-row digits can't start an identifier:
     `1` → `Digit1` … `0` → `Digit0`. One line per value or a few per line,
     in header order.
   - `MouseInput`, `GamepadInput`: as written in the manifest.
2. Change every `vk: string` parameter in `keyboard.nim`, `mouse.nim`,
   `gamepad.nim` to `k: Key`, `m: MouseInput`, `b: GamepadInput`, and
   `keyboardState`/`mouseState`/`gamepadState` in `input.nim` likewise. An
   enum value is always a valid slot, so `keyboardState` and `mouseState`
   return `ptr InputState` (not `nil ptr`) and the "unknown name" branches in
   `keyboard.nim`/`mouse.nim` go away; `gamepadState` stays `nil ptr`
   because `gid` can still be out of range.
3. Delete the name lookups: `sameName`, `inputKeyIndex`, `gamepadIndex`,
   `mouseIndex` and anything only they used. `pumpEvent` keeps indexing the
   state tables by the SDL scancode/button/axis integer as it does now.
4. Tests: in `tests/tinput.nim` and `tests/tkit.nim`, rewrite every call to
   the enum form. Replace the name-table tests (`gamepadIndex("A") == …`
   etc.) with ordinal checks against SDL: e.g.
   `assert ord(GamepadInput.South) == int(SDL_GAMEPAD_BUTTON_SOUTH)`,
   `ord(GamepadInput.R2) == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)`,
   `ord(Key.F11) == int(SDL_SCANCODE_F11)` for a spread of keys (first, last,
   letters, digits, modifiers, keypad, F-keys, media keys) — bind any SDL
   constant the test needs in `ffi/sdl_input.nim` if it is missing. Tests
   that checked case-insensitive aliases (`"LY"`, `"BACK"`, `"lmb"`) or
   unknown names have no enum counterpart: delete them and list them in
   your report.
5. Doc comments in your files that show `keyboard.down("…")`-style calls:
   update to the enum form.

Keep everything else as it is: `InputState` logic, edge detection, touch,
gesture and dollar names (those are user-chosen strings and stay strings),
`mouse.cursor(shape: int)`, the constants.

## You own

- `src/kit/input.nim`, `src/kit/keyboard.nim`, `src/kit/mouse.nim`,
  `src/kit/gamepad.nim`, `src/kit/ffi/sdl_input.nim` (only to add missing
  SDL constants)
- `tests/tinput.nim`, `tests/tkit.nim`, `tests/ttouch.nim` (only if it
  breaks)

Read only: `docs/PORTING.md`, `docs/STYLE.md`, KIT's
`kits/kit.io/kit.input.h`. The demos are a separate card (`w6-input-demos`,
after you): they will not compile once you change the API, so don't build
them and don't touch them.

## Rules

- Follow `nimony-porting`: natural Nimony code, no workarounds. If Nimony
  rejects something the contract needs (holey enum, enum as proc param,
  `ord` on it), write the natural form, mark `# GAP: …`, add a row to the
  Gaps table in `docs/PORTING.md`, draft a bug report with
  `nimony-bug-reporting`, and report it. Don't change the contract.
- No behaviour change for valid inputs.
- Use `--nimcache:nimcache/w6-input-enums` (`-rel` suffix for release).
- Don't commit.

## Acceptance

```sh
for t in tinput tkit ttouch; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w6-input-enums -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w6-input-enums-rel -p:src tests/$t.nim
done
grep -rn 'vk: string\|inputKeyIndex\|gamepadIndex\|mouseIndex' src tests   # no hits
```

Report: the exported API (the enum declarations' first/last lines and value
count for `Key`, the new proc signatures), deleted tests, any gaps, and the
exact commands above with their output.
