-- ffi/542_ffi_global_variable.lua -- data symbols through a global load.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

ffi.cdef[[
extern int helper_global_542;
void helper_set_global_542 (int);
]]

do H.eq(ffi.C.helper_global_542, 42, "global variable initial") end

do
  lib.helper_set_global_542(50)
  H.eq(ffi.C.helper_global_542, 50, "global variable after set")
end

do
  H.eq(lib.helper_global_542, 50, "namespace variable")
end

do
  ffi.C.helper_global_542 = 60
  H.eq(lib.helper_global_542, 60, "write through ffi.C")
end

do
  lib.helper_set_global_542(70)
  H.eq(ffi.C.helper_global_542, 70, "set after write")
end

print("ffi/542_ffi_global_variable ok")
