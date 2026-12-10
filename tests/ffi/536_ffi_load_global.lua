-- ffi/536_ffi_load_global.lua -- ffi.load with the global flag.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

ffi.cdef[[
int helper_sum8 (int, int, int, int, int, int, int, int);
]]

do
  H.eq(type(lib), "userdata", "global namespace")
end

do
  H.eq(ffi.C.helper_sum8(1, 2, 3, 4, 5, 6, 7, 8), 36,
       "symbol through ffi.C")
end

do
  H.eq(lib.helper_sum8(1, 1, 1, 1, 1, 1, 1, 1), 8,
       "symbol through namespace")
end

do
  H.eq(ffi.C.helper_sum8(2, 2, 2, 2, 2, 2, 2, 2), 16,
       "repeat global symbol")
end

do
  local again = ffi.load("tests/tmp/libluar_ffi_helper.so", true)
  H.eq(again.helper_sum8(3, 3, 3, 3, 3, 3, 3, 3), 24,
       "second global load")
end

print("ffi/536_ffi_load_global ok")
