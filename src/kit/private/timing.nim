## Frame timing shared by `kit.loop` (writes it) and `render` (reads it, and
## sets the target frequency from vsync). KIT keeps it in `kit.timing`.

{.feature: "assumeSync".}

var
  frequency*: float32 = 0   ## target frames per second, from vsync
  dt*: float32 = 0          ## seconds per frame
  fps*: int = 0             ## frames counted over the last second
