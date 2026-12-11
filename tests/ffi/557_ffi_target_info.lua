-- ffi/557_ffi_target_info.lua -- ffi target identity and ABI flags.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do H.eq(ffi.os, "Linux", "os") end
do H.eq(ffi.arch, "x64", "arch") end

do
  H.eq(ffi.abi("64bit"), true, "64-bit ABI")
  H.eq(ffi.abi("le"), true, "little endian")
end

do
  H.eq(ffi.abi("fpu"), true, "FPU ABI")
  H.eq(ffi.abi("hardfp"), true, "hardfp ABI")
end

do
  H.eq(ffi.abi("no-such-flag"), false, "unknown ABI flag")
end

do
  ffi.callback_error()
  H.eq(ffi.callback_error(), nil, "no pending callback error")
end

print("ffi/557_ffi_target_info ok")
