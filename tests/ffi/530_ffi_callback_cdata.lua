-- ffi/530_ffi_callback_cdata.lua -- callbacks with cdata arguments/returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local f = ffi.cast("int64_t (*)(int64_t)", function (x) return x + 1 end)
  H.eq(tostring(f(ffi.cast("int64_t", 5))), "6LL", "int64 callback")
end

do
  local f = ffi.cast("int (*)(int *)", function (p) return p[0] end)
  local a = ffi.new("int[1]", {7})
  H.eq(f(a), 7, "pointer callback")
end

do
  local f = ffi.cast("int (*)(int *)", function (p) return p == nil and -1 or p[0] end)
  H.eq(f(nil), -1, "null pointer callback")
end

do
  local f = ffi.cast("double (*)(double)", function (x) return x * 2.0 end)
  H.eq(f(1.25), 2.5, "double callback")
end

do
  local f = ffi.cast("int64_t (*)(int64_t)", function (x) return ffi.cast("int64_t", x * 2) end)
  H.eq(tostring(f(ffi.cast("int64_t", 21))), "42LL", "cdata return")
end

print("ffi/530_ffi_callback_cdata ok")
