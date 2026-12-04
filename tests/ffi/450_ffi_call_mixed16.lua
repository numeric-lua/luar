-- ffi/450_ffi_call_mixed16.lua -- sixteen-argument mixed heap call.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
double helper_mix16 (int, double, int, double, const char *, int, double,
                     int, const char *, int, double, int, const char *, int,
                     double, int);
]]

local function baseline ()
  return lib.helper_mix16(1, 2, 3, 4, "ab", 5, 6, 7, "cde", 8, 9, 10, "f",
                          11, 12, 13)
end

do
  H.eq(baseline(), 97, "mixed16 baseline")
end

do
  local s = ffi.new("const char *", "abc")
  H.eq(lib.helper_mix16(0, 0, 0, 0, s, 0, 0, 0, s, 0, 0, 0, s, 0, 0, 0),
       9, "mixed16 pointer strings")
end

do
  local a = ffi.new("char[?]", 5, "abcd")
  local b = ffi.new("char[?]", 3, "xy")
  H.eq(lib.helper_mix16(0, 0, 0, 0, a, 0, 0, 0, b, 0, 0, 0, a, 0, 0, 0),
       10, "mixed16 cdata strings")
end

do
  for i = 1, 50 do
    H.eq(lib.helper_mix16(i, 0, 0, 0, "", 0, 0, 0, "", 0, 0, 0, "", 0, 0, 0),
         i, "mixed16 repeat " .. i)
  end
end

do
  H.raises(function ()
    lib.helper_mix16(0, 0, 0, 0, {}, 0, 0, 0, "", 0, 0, 0, "", 0, 0, 0)
  end, "cannot convert")
  H.eq(baseline(), 97, "mixed16 recovery")
end

print("ffi/450_ffi_call_mixed16 ok")
