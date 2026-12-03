-- tests/ffi/405_c_const_cache.lua -- cached enum/#define constants.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/405_c_const_cache: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
ffi.cdef[[
enum { ALPHA = 10, BETA = 20, GAMMA = 30, DELTA = 40 };
int abs (int);
]]

H.eq(ffi.C.ALPHA, 10)
H.eq(ffi.C.BETA, 20)
H.eq(ffi.C.GAMMA, 30)
H.eq(ffi.C.DELTA, 40)

-- Alternate constants and a function through the same four-slot cache.
for index = 1, 20 do
  H.eq(ffi.C.ALPHA, 10)
  H.eq(ffi.C.abs(-3), 3)
  H.eq(ffi.C.DELTA, 40)
  H.eq(rawequal(ffi.C.abs, ffi.C.abs), true)
end

-- A missing constant still reports the declaration error.
H.raises(function () return ffi.C.NOT_DECLARED end, "missing declaration")

print("ffi/405_c_const_cache ok")
