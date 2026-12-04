-- ffi/444_ffi_call_mixed_heap.lua -- nine-argument mixed call on the heap
-- argument-array path.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
double helper_mix9 (int, double, int, double, const char *, int, double,
                    int, const char *);
]]

do
  H.eq(lib.helper_mix9(1, 2.0, 3, 4.0, "abc", 5, 6.0, 7, "de"),
       33.0, "mixed nine arguments")
end

do
  H.eq(lib.helper_mix9(0, 0.0, 0, 0.0, "", 0, 0.0, 0, ""),
       0.0, "mixed nine empty strings")
end

do
  local a = ffi.new("char[?]", 5, "abcd")
  local b = ffi.new("char[?]", 3, "xy")
  H.eq(lib.helper_mix9(0, 0.0, 0, 0.0, a, 0, 0.0, 0, b),
       6.0, "mixed nine cdata strings")
end

do
  local s = ffi.new("const char *", "hello")
  H.eq(lib.helper_mix9(0, 0.0, 0, 0.0, s, 0, 0.0, 0, s),
       10.0, "mixed nine pointer strings")
end

do
  for i = 1, 50 do
    H.eq(lib.helper_mix9(i, 0.0, 0, 0.0, "x", 0, 0.0, 0, "y"), i + 2,
         "mixed nine repeat " .. i)
  end
end

print("ffi/444_ffi_call_mixed_heap ok")
