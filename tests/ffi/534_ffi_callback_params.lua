-- ffi/534_ffi_callback_params.lua -- arrays and function pointers as args.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local f = ffi.cast("int (*)(int[3])", function (a) return a[0] end)
  local arr = ffi.new("int[3]", {4, 5, 6})
  H.eq(f(arr), 4, "array parameter first")
end

do
  local f = ffi.cast("int (*)(int[3])",
                     function (a) return a[0] + a[1] + a[2] end)
  local arr = ffi.new("int[3]", {4, 5, 6})
  H.eq(f(arr), 15, "array parameter sum")
end

do
  local inner = ffi.cast("int (*)(int)", function (x) return x * 2 end)
  local outer = ffi.cast("int (*)(int (*)(int))", function (fp) return fp(3) end)
  H.eq(outer(inner), 6, "function pointer parameter")
end

do
  local inner = ffi.cast("int (*)(int)", function (x) return x + 1 end)
  local outer = ffi.cast("int (*)(int (*)(int), int)",
                          function (fp, v) return fp(v) end)
  H.eq(outer(inner, 9), 10, "function pointer and value")
end

do
  local f = ffi.cast("int (*)(void *)", function (p) return p == nil and 1 or 0 end)
  H.eq(f(nil), 1, "null void pointer")
end

print("ffi/534_ffi_callback_params ok")
