-- ffi/538_ffi_global_late_cdef.lua -- cdef after a global load.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

do
  local ok = pcall(function () return ffi.C.helper_sum4_538 end)
  H.eq(ok, false, "symbol missing before cdef")
end

ffi.cdef "int helper_sum4_538 (int, int, int, int);"

do
  H.eq(ffi.C.helper_sum4_538(1, 2, 3, 4), 10, "symbol after cdef")
end

do
  H.eq(lib.helper_sum4_538(1, 1, 1, 1), 4, "namespace after cdef")
end

do
  H.eq(ffi.C.helper_sum4_538(0, 0, 0, 0), 0, "repeat global")
end

print("ffi/538_ffi_global_late_cdef ok")
