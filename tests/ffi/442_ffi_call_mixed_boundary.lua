-- ffi/442_ffi_call_mixed_boundary.lua -- eight-argument mixed scalar call.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
double helper_mix8 (int, double, int, double, const char *, int, double, int);
]]

do
  H.eq(lib.helper_mix8(1, 2.0, 3, 4.0, "abc", 5, 6.0, 7), 31.0,
       "mixed eight arguments")
end

do
  H.eq(lib.helper_mix8(0, 0.0, 0, 0.0, "", 0, 0.0, 0), 0.0,
       "mixed empty string")
end

do
  local s = string.rep("x", 20)
  H.eq(lib.helper_mix8(0, 0.0, 0, 0.0, s, 0, 0.0, 0), 20.0,
       "mixed long string")
end

do
  local b = ffi.new("char[?]", 6, "hello")
  H.eq(lib.helper_mix8(0, 0.0, 0, 0.0, b, 0, 0.0, 0), 5.0,
       "mixed cdata string")
end

do
  local s = ffi.new("const char *", "ab")
  H.eq(lib.helper_mix8(2, 0.0, 0, 0.0, s, 0, 0.0, 0), 4.0,
       "mixed pointer string")
end

print("ffi/442_ffi_call_mixed_boundary ok")
