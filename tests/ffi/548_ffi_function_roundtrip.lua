-- ffi/548_ffi_function_roundtrip.lua -- function -> void* -> function pointer.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_sum8 (int, int, int, int, int, int, int, int);"

local fn = lib.helper_sum8
local p = ffi.cast("void *", fn)
local back = ffi.cast("int (*)(int, int, int, int, int, int, int, int)", p)

do H.eq(type(p), "cdata", "void pointer type") end
do H.eq(back(1, 2, 3, 4, 5, 6, 7, 8), 36, "roundtrip call") end

do
  H.eq(ffi.cast("void *", back) == p, true, "roundtrip address")
end

do
  H.eq(back(8, 7, 6, 5, 4, 3, 2, 1), 36, "second roundtrip call")
end

do
  H.eq(ffi.cast("void *", fn) == p, true, "original address stable")
end

print("ffi/548_ffi_function_roundtrip ok")
