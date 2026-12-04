-- tests/ffi/462_platform.lua -- ffi.os/arch/abi, NULL, errno and the
-- default namespace.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/462_platform: skipped (FFI unavailable)")
  return
end
local H = dofile("tests/helpers.lua")

H.eq(type(ffi.os), "string")
H.eq(type(ffi.arch), "string")
H.check(#ffi.os > 0 and #ffi.arch > 0, "platform names")
local flags = {"32bit", "64bit", "le", "be", "fpu", "softfp", "hardfp",
               "eabi", "win", "gc64", "arm", "x64", "x86", "ppc", "mips"}
local seen_true = 0
for _, name in ipairs(flags) do
  local value = ffi.abi(name)
  H.eq(type(value), "boolean", "abi " .. name)
  if value then seen_true = seen_true + 1 end
end
H.check(seen_true >= 2, "at least two abi flags are set")
H.check(not ffi.abi("hardfp") or not ffi.abi("softfp"), "fp flags exclusive")
H.check(ffi.abi("64bit") ~= ffi.abi("32bit"), "word size flag")

H.eq(ffi.cast("void *", 0), ffi.NULL)
H.eq(ffi.cast("void *", 0), nil)
H.eq(ffi.errno(0), 0)
H.eq(ffi.errno(22), 0)	-- returns the previous errno, then stores 22
H.eq(ffi.errno(), 22)
H.eq(ffi.errno(0), 22)
H.eq(ffi.errno(), 0)
H.eq(ffi.abi("bogus"), false)
H.raises(function () return ffi.abi() end, "string expected")

local defaults = ffi.load()
H.eq(type(defaults), "userdata")
H.raises(function () return ffi.C.this_symbol_does_not_exist_462 end,
         "missing declaration")

print("ffi/462_platform ok")
