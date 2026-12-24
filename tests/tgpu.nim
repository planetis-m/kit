import std/[assertions, strutils, syncio]
import kit/[gpu, sdl]

proc openDownload(device: GpuDevice; size: int): nil ptr SDL_GPUTransferBuffer =
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD, size: uint32(size))
  result = SDL_CreateGPUTransferBuffer(device, addr info)

proc check(device: GpuDevice) {.raises.} =
  var pixels = default(array[3 * 2 * 4, uint8])
  for i in 0..<pixels.len: pixels[i] = uint8(i * 7 + 1)
  var texture = uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM, 3, 2,
    4, addr pixels[0])
  let numbers = @[3'u32, 1'u32, 4'u32, 1'u32, 5'u32]
  var buffer = uploadBuffer(device, SDL_GPU_BUFFERUSAGE_INDEX, numbers)
  assert texture != nil and buffer != nil

  # Both come back as they went in.
  let fromTexture = openDownload(device, pixels.len)
  let fromBuffer = openDownload(device, numbers.len * 4)
  assert fromTexture != nil and fromBuffer != nil
  let commands = openCommands(device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var region = SDL_GPUTextureRegion(texture: texture, w: 3, h: 2, d: 1)
  var target = SDL_GPUTextureTransferInfo(transfer_buffer: fromTexture,
    pixels_per_row: 3, rows_per_layer: 2)
  SDL_DownloadFromGPUTexture(pass, addr region, addr target)
  var part = SDL_GPUBufferRegion(buffer: buffer, size: uint32(numbers.len * 4))
  var place = SDL_GPUTransferBufferLocation(transfer_buffer: fromBuffer)
  SDL_DownloadFromGPUBuffer(pass, addr part, addr place)
  SDL_EndGPUCopyPass(pass)
  submit(commands)
  assert SDL_WaitForGPUIdle(device)

  let seenPixels = cast[nil ptr UncheckedArray[uint8]](
    SDL_MapGPUTransferBuffer(device, fromTexture, false))
  assert seenPixels != nil
  if seenPixels != nil:
    for i in 0..<pixels.len: assert seenPixels[i] == pixels[i]
  SDL_UnmapGPUTransferBuffer(device, fromTexture)
  let seenNumbers = cast[nil ptr UncheckedArray[uint32]](
    SDL_MapGPUTransferBuffer(device, fromBuffer, false))
  assert seenNumbers != nil
  if seenNumbers != nil:
    for i in 0..<numbers.len: assert seenNumbers[i] == numbers[i]
  SDL_UnmapGPUTransferBuffer(device, fromBuffer)
  SDL_ReleaseGPUTransferBuffer(device, fromTexture)
  SDL_ReleaseGPUTransferBuffer(device, fromBuffer)

  # `close` resets, and closing twice is harmless.
  var sampler = openSampler(device, SDL_GPU_SAMPLERADDRESSMODE_REPEAT,
    SDL_GPU_SAMPLERADDRESSMODE_REPEAT)
  let binding = sampled(texture, sampler)
  assert binding.texture == texture and binding.sampler == sampler
  close(device, texture)
  close(device, texture)
  close(device, buffer)
  close(device, sampler)
  assert texture == nil and buffer == nil and sampler == nil

  # Nothing to upload is an error that says so.
  try:
    discard uploadBuffer(device, SDL_GPU_BUFFERUSAGE_INDEX, newSeq[uint32](0))
    assert false
  except ErrorCode as e:
    assert e == ValueError
    assert startsWith($SDL_GetError(), "uploadBuffer: ")
  try:
    discard uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM, 1, 1, 4,
      nil)
    assert false
  except ErrorCode as e:
    assert e == ValueError

proc main() {.raises.} =
  # Vulkan needs a video driver that knows it; the dummy one doesn't.
  discard SDL_SetHint("SDL_VIDEO_DRIVER", "offscreen")
  let device =
    if SDL_Init(SDL_INIT_VIDEO):
      SDL_CreateGPUDevice(SDL_GPU_SHADERFORMAT_SPIRV, false, nil)
    else: nil
  if device == nil:
    echo "skip: no GPU device: ", $SDL_GetError()
  else:
    check(device)
    SDL_DestroyGPUDevice(device)
    echo "ok"
  SDL_Quit()

try: main()
except: quit "FAILURE: tgpu"
