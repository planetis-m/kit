# Vendored sources and headers

Only files included by the build are vendored here. Paths match the include
paths used by the C glue in `src/kit/ffi/c/`:

- `vendor/3rd/...` is searched as `3rd/...` and as a `-idirafter` root.
- `vendor/kit/...` is searched as `kit/...`.
- `vendor/kits/kit.al/...` is searched with `-I` for the audio sources and
  their declarations.
- `vendor/kits/kit.ui/...` is searched as `kits/kit.ui/...`.

License texts for the files that embed one are in the files themselves; the
notices below record the origin and license of every file.

## KIT sources and adapters

These files come from the KIT repository and carry no separate license header.
KIT as a whole is multi-licensed under the μLicense, the Unlicense, 0-BSD and
MIT-0 (see KIT's `LICENSE.μ`); these files are used here under those terms.

| File | Bytes | Origin | License |
|---|---:|---|---|
| `kit/kit.alloc.h` | 4338 | KIT `kit/kit.alloc.h` | KIT LICENSE.μ (μLicense / Unlicense / 0BSD / MIT-0) |
| `kit/kit.array.h` | 3767 | KIT `kit/kit.array.h` | KIT LICENSE.μ |
| `kit/kit.common.h` | 1609 | KIT `kit/kit.common.h` | KIT LICENSE.μ |
| `kit/kit.ifndef.h` | 4845 | KIT `kit/kit.ifndef.h` | KIT LICENSE.μ |
| `kit/kit.macros.h` | 3757 | KIT `kit/kit.macros.h` (includes a note that `AUTORUN` is based on public-domain code by Joe Lowe) | KIT LICENSE.μ; public domain snippet |
| `kit/kit.zrealloc.h` | 1618 | KIT `kit/kit.zrealloc.h` | KIT LICENSE.μ |
| `kits/kit.ui/3rd_imgui_notify.h` | 18909 | KIT `kits/kit.ui/3rd_imgui_notify.h`; C port by r-lyeh of imgui-notify by patrickcjk (https://github.com/patrickcjk/imgui-notify) | No inline notice; KIT LICENSE.μ |
| `3rd/hey_imgui.h` | 1293 | KIT `3rd/hey_imgui.h` (Dear ImGui / cimgui glue) | No inline notice; KIT LICENSE.μ |
| `3rd/hey_imgui.cc` | 1431 | KIT `3rd/hey_imgui.cc` (Dear ImGui / cimgui glue) | No inline notice; KIT LICENSE.μ |

## Single-header codecs

| File | Bytes | Origin | License |
|---|---:|---|---|
| `3rd/3rd_stb_image.h` | 278442 | stb_image v2.34, Sean Barrett, https://github.com/nothings/stb | Dual MIT / Public Domain (Unlicense) |
| `3rd/3rd_stb_image_write.h` | 80947 | stb_image_write v1.19, Sean Barrett, https://github.com/nothings/stb | Dual MIT / Public Domain (Unlicense) |
| `3rd/3rd_koi_image.h` | 49303 | koi_image v1.05, Marceli Antosik, https://github.com/Muppetsg2/koi | Dual MIT / Public Domain (Unlicense) |
| `3rd/3rd_tiny_webp.h` | 195926 | tiny_webp by justus2510 (https://github.com/justus2510/tiny-webp), derived from Google's WebP spec code | BSD 3-Clause (Copyright (c) 2010, 2011 Google Inc.; Copyright (c) 2025 justus2510) |
| `3rd/3rd_sdl_gesture.h` | 29934 | SDL_gesture, https://github.com/libsdl-org/SDL_gesture (Copyright (C) 1997-2022 Sam Lantinga) | zlib license |

## Dear ImGui and cimgui

The cimgui files are generated bindings for Dear ImGui. cimgui is MIT-licensed
(Copyright (c) 2015 Stephan Dilly, `3rd/cimgui/LICENSE` in KIT); Dear ImGui is
MIT-licensed (Copyright (c) 2014-2026 Omar Cornut, `3rd/cimgui/imgui/LICENSE.txt`
in KIT). The `imstb_*` headers are Sean Barrett's public-domain/MIT code and
individual files in `imgui_draw.cpp` carry their own MIT notices.

| File | Bytes | Origin | License |
|---|---:|---|---|
| `3rd/cimgui/cimconfig.h` | 13 | KIT `3rd/cimgui/cimconfig.h` (cimgui) | MIT (cimgui / Dear ImGui) |
| `3rd/cimgui/cimgui.cpp` | 223583 | KIT `3rd/cimgui/cimgui.cpp` (cimgui, generated from Dear ImGui 1.92.7) | MIT (cimgui / Dear ImGui) |
| `3rd/cimgui/cimgui.h` | 266530 | KIT `3rd/cimgui/cimgui.h` (cimgui, generated from Dear ImGui 1.92.7) | MIT (cimgui / Dear ImGui) |
| `3rd/cimgui/cimgui_impl.h` | 11595 | KIT `3rd/cimgui/cimgui_impl.h` (cimgui) | MIT (cimgui / Dear ImGui) |
| `3rd/cimgui/imgui/imconfig.h` | 12173 | KIT `3rd/cimgui/imgui/imconfig.h` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui.cpp` | 1273800 | KIT `3rd/cimgui/imgui/imgui.cpp` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_demo.cpp` | 604258 | KIT `3rd/cimgui/imgui/imgui_demo.cpp` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_draw.cpp` | 378655 | KIT `3rd/cimgui/imgui/imgui_draw.cpp` (Dear ImGui) | MIT (Dear ImGui), with embedded third-party notices |
| `3rd/cimgui/imgui/imgui.h` | 457812 | KIT `3rd/cimgui/imgui/imgui.h` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdl3.cpp` | 67029 | KIT `3rd/cimgui/imgui/imgui_impl_sdl3.cpp` (Dear ImGui SDL3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdl3.h` | 4416 | KIT `3rd/cimgui/imgui/imgui_impl_sdl3.h` (Dear ImGui SDL3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdlgpu3.cpp` | 40146 | KIT `3rd/cimgui/imgui/imgui_impl_sdlgpu3.cpp` (Dear ImGui SDLGPU3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdlgpu3.h` | 4482 | KIT `3rd/cimgui/imgui/imgui_impl_sdlgpu3.h` (Dear ImGui SDLGPU3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdlgpu3_shaders.h` | 67445 | KIT `3rd/cimgui/imgui/imgui_impl_sdlgpu3_shaders.h` (Dear ImGui SDLGPU3 backend shaders) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdlrenderer3.cpp` | 15780 | KIT `3rd/cimgui/imgui/imgui_impl_sdlrenderer3.cpp` (Dear ImGui SDLRenderer3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_impl_sdlrenderer3.h` | 3115 | KIT `3rd/cimgui/imgui/imgui_impl_sdlrenderer3.h` (Dear ImGui SDLRenderer3 backend) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_internal.h` | 328593 | KIT `3rd/cimgui/imgui/imgui_internal.h` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_tables.cpp` | 256047 | KIT `3rd/cimgui/imgui/imgui_tables.cpp` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imgui_widgets.cpp` | 548924 | KIT `3rd/cimgui/imgui/imgui_widgets.cpp` (Dear ImGui) | MIT (Dear ImGui) |
| `3rd/cimgui/imgui/imstb_rectpack.h` | 20346 | stb_rect_pack, Sean Barrett (Dear ImGui copy) | Public Domain / MIT |
| `3rd/cimgui/imgui/imstb_textedit.h` | 60111 | stb_textedit, Sean Barrett (Dear ImGui copy) | Public Domain / MIT |
| `3rd/cimgui/imgui/imstb_truetype.h` | 199503 | stb_truetype, Sean Barrett (Dear ImGui copy) | Public Domain / MIT |

## Audio (MojoAL and decoders)

| File | Bytes | Origin | License |
|---|---:|---|---|
| `kits/kit.al/3rd_mojoal.c` | 192278 | MojoAL, Ryan C. Gordon, https://github.com/icculus/mojoal (VBAP code is CC0/public domain) | zlib license |
| `kits/kit.al/AL/al.h` | 25957 | OpenAL API header bundled with KIT's MojoAL copy | No license notice in the file |
| `kits/kit.al/AL/alc.h` | 8796 | OpenAL API header bundled with KIT's MojoAL copy | No license notice in the file |
| `kits/kit.al/3rd_dr_wav.h` | 347697 | dr_wav v0.14.7, David Reid, https://github.com/mackron/dr_libs | Dual Public Domain (Unlicense) / MIT-0 |
| `kits/kit.al/3rd_dr_mp3.h` | 204532 | dr_mp3 v0.7.5, David Reid, https://github.com/mackron/dr_libs | Dual Public Domain (Unlicense) / MIT-0 |
| `kits/kit.al/3rd_dr_flac.h` | 549743 | dr_flac v0.13.5, David Reid, https://github.com/mackron/dr_libs | Dual Public Domain (Unlicense) / MIT-0 |
| `kits/kit.al/3rd_stb_vorbis.c` | 199371 | stb_vorbis v1.25, Sean Barrett, https://github.com/nothings/stb | Dual MIT / Public Domain (Unlicense) |

## Demo assets

The copied demo assets and their licenses/attributions are listed in
`demos/art/LICENSES.md`.
