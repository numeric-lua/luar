-- ffi/549_ffi_function_type.lua -- function cdata type queries.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_sum8 (int, int, int, int, int, int, int, int);"

local fn = lib.helper_sum8
local ct = ffi.typeof(fn)

do H.eq(type(ct), "cdata", "function ctype") end
do H.eq(ffi.istype(ct, fn), true, "istype function") end

do
  H.raises(function () ffi.sizeof(ct) end, "unknown or too large")
end

do
  local copy = ffi.cast("int (*)(int, int, int, int, int, int, int, int)", fn)
  H.eq(copy(1, 2, 3, 4, 5, 6, 7, 8), 36, "cast to pointer type")
end

do
  H.eq(ffi.istype("int (*)(int, int, int, int, int, int, int, int)", fn),
       false, "function type is not a pointer type")
end

print("ffi/549_ffi_function_type ok")
