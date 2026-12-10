-- ffi/537_ffi_global_lifetime.lua -- global symbols survive namespace GC.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
ffi.cdef[[
int helper_sum8 (int, int, int, int, int, int, int, int);
]]

local fn
do
  local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)
  fn = lib.helper_sum8
  H.eq(fn(1, 1, 1, 1, 1, 1, 1, 1), 8, "namespace function")
  lib = nil
end

collectgarbage("collect")
collectgarbage("collect")

do
  H.eq(fn(2, 2, 2, 2, 2, 2, 2, 2), 16, "held function after GC")
end

do
  H.eq(ffi.C.helper_sum8(3, 3, 3, 3, 3, 3, 3, 3), 24,
       "global symbol after GC")
end

do
  local again = ffi.load("tests/tmp/libluar_ffi_helper.so", true)
  H.eq(again.helper_sum8(4, 4, 4, 4, 4, 4, 4, 4), 32,
       "reload after GC")
end

print("ffi/537_ffi_global_lifetime ok")
