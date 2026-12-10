-- ffi/547_ffi_namespace_identity.lua -- namespace/function identity across loads.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
ffi.cdef "int helper_sum8 (int, int, int, int, int, int, int, int);"

local a = ffi.load("tests/tmp/libluar_ffi_helper.so")
local b = ffi.load("tests/tmp/libluar_ffi_helper.so")

do
  H.eq(a == b, false, "namespaces are distinct")
end

do
  H.eq(a.helper_sum8 == b.helper_sum8, true, "function cdata shared")
end

do
  local pa = ffi.cast("void *", a.helper_sum8)
  local pb = ffi.cast("void *", b.helper_sum8)
  H.eq(pa == pb, true, "same code address")
end

do
  H.eq(a.helper_sum8(1, 1, 1, 1, 1, 1, 1, 1), 8, "first namespace call")
  H.eq(b.helper_sum8(2, 2, 2, 2, 2, 2, 2, 2), 16, "second namespace call")
end

do
  b = nil
  collectgarbage("collect")
  H.eq(a.helper_sum8(3, 3, 3, 3, 3, 3, 3, 3), 24, "first survives second")
end

print("ffi/547_ffi_namespace_identity ok")
