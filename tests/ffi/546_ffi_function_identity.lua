-- ffi/546_ffi_function_identity.lua -- cached function cdata identity.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
int helper_sum8 (int, int, int, int, int, int, int, int);
]]

local fn = lib.helper_sum8

do
  H.eq(lib.helper_sum8 == fn, true, "repeated lookup identity")
  H.eq(type(fn), "cdata", "function cdata type")
end

do
  local p1 = ffi.cast("void *", fn)
  local p2 = ffi.cast("void *", lib.helper_sum8)
  H.eq(p1 == p2, true, "same code address")
end

do
  H.eq(fn(1, 2, 3, 4, 5, 6, 7, 8), 36, "call")
end

do
  collectgarbage("collect")
  H.eq(fn(1, 1, 1, 1, 1, 1, 1, 1), 8, "call after GC")
end

do
  local again = lib.helper_sum8
  H.eq(again == fn, true, "lookup after GC identity")
end

print("ffi/546_ffi_function_identity ok")
