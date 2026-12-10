-- ffi/550_ffi_function_ctype_identity.lua -- function vs pointer ctypes.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef "int helper_sum8 (int, int, int, int, int, int, int, int);"

local sig = "int (int, int, int, int, int, int, int, int)"
local ptr = "int (*)(int, int, int, int, int, int, int, int)"
local fn = lib.helper_sum8

do H.eq(ffi.typeof(fn) == ffi.typeof(sig), true, "function ctype identity") end
do H.eq(ffi.typeof(fn) == ffi.typeof(ptr), false, "pointer ctype distinct") end
do H.eq(ffi.istype(sig, fn), true, "istype function signature") end
do H.eq(ffi.istype(ptr, fn), false, "istype pointer signature") end

do
  H.eq(ffi.cast(ptr, fn)(1, 2, 3, 4, 5, 6, 7, 8), 36, "cast signature call")
end

print("ffi/550_ffi_function_ctype_identity ok")
