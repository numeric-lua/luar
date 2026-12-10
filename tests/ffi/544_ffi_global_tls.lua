-- ffi/544_ffi_global_tls.lua -- TLS data through a global load.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

ffi.cdef "extern __thread int ffi_tls_counter;"

ffi.C.ffi_tls_counter = 11

do H.eq(ffi.C.ffi_tls_counter, 11, "global TLS initial") end
do H.eq(lib.ffi_tls_counter, 11, "namespace TLS initial") end

do
  ffi.C.ffi_tls_counter = 20
  H.eq(lib.ffi_tls_counter, 20, "TLS write visible")
end

do
  ffi.C.ffi_tls_counter = ffi.C.ffi_tls_counter + 1
  H.eq(ffi.C.ffi_tls_counter, 21, "TLS increment")
end

do
  ffi.C.ffi_tls_counter = 11
  H.eq(lib.ffi_tls_counter, 11, "TLS reset")
end

print("ffi/544_ffi_global_tls ok")
