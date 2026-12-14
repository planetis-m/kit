## KIT's colour palette service.

{.feature: "assumeSync".}

var paletteStore: seq[uint32] = @[]

proc set*(index, color: uint32) =
  let idx = int(index)
  if idx >= paletteStore.len:
    # KIT resizes the array to `index` and then writes palette_[index], one
    # past the end; resize to index + 1 and write the requested slot.
    paletteStore.setLen(idx + 1)
  paletteStore[idx] = color

proc get*(index: uint32): uint32 =
  let idx = int(index)
  # KIT reads palette_[index] without a bounds check.
  result = 0'u32
  if idx >= 0 and idx < paletteStore.len:
    result = paletteStore[idx]
