-- ffi/545_ffi_tls_coroutines.lua -- TLS is shared by coroutines on one thread.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local lib = ffi.load("tests/tmp/libluar_ffi_helper.so", true)

ffi.cdef "extern __thread int ffi_tls_counter;"

ffi.C.ffi_tls_counter = 11

do
  local co = coroutine.create(function ()
    coroutine.yield(ffi.C.ffi_tls_counter)
    ffi.C.ffi_tls_counter = 30
  end)
  local ok, v = coroutine.resume(co)
  H.eq(ok, true, "coroutine resume")
  H.eq(v, 11, "coroutine reads TLS")
  coroutine.resume(co)
  H.eq(ffi.C.ffi_tls_counter, 30, "coroutine writes TLS")
end

do
  local co = coroutine.create(function () return ffi.C.ffi_tls_counter end)
  local ok, v = coroutine.resume(co)
  H.eq(ok, true, "second coroutine resume")
  H.eq(v, 30, "second coroutine sees value")
end

do
  local co = coroutine.wrap(function () ffi.C.ffi_tls_counter = 40 end)
  co()
  H.eq(ffi.C.ffi_tls_counter, 40, "wrap writes TLS")
end

do
  ffi.C.ffi_tls_counter = 11
  H.eq(lib.ffi_tls_counter, 11, "reset TLS")
end

print("ffi/545_ffi_tls_coroutines ok")
