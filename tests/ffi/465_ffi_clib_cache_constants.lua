-- ffi/465_ffi_clib_cache_constants.lua -- function/constant cache eviction.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
extern const int helper_const_a;
extern const int helper_const_b;
extern const int helper_const_c;
extern const int helper_const_d;
int abs(int);
]]

do
  H.eq(lib.helper_const_a, 11, "const a")
  H.eq(lib.helper_const_b, 22, "const b")
  H.eq(lib.helper_const_c, 33, "const c")
  H.eq(lib.helper_const_d, 44, "const d")
end

do
  H.eq(lib.abs(-5), 5, "function evicts constants")
  H.eq(lib.helper_const_a, 11, "const a after function")
  H.eq(lib.helper_const_d, 44, "const d after function")
end

do
  for i = 1, 20 do
    H.eq(lib.helper_const_b, 22, "const repeat " .. i)
    H.eq(lib.abs(-i), i, "function repeat " .. i)
  end
end

do
  H.eq(lib.helper_const_c, 33, "const c final")
  H.eq(lib.abs(-7), 7, "function final")
  H.eq(lib.helper_const_a, 11, "const a final")
end

print("ffi/465_ffi_clib_cache_constants ok")
