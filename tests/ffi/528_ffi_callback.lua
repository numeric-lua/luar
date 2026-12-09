-- ffi/528_ffi_callback.lua -- direct calls through ffi.cast callbacks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local f = ffi.cast("int (*)(int)", function (x) return x * 2 end)
  H.eq(f(3), 6, "int callback 3")
  H.eq(f(5), 10, "int callback 5")
end

do
  local g = ffi.cast("double (*)(double)", function (x) return x + 0.5 end)
  H.eq(g(1.5), 2.0, "double callback")
end

do
  local function helper (x) return x - 1 end
  local f = ffi.cast("int (*)(int)", function (x) return helper(x) end)
  H.eq(f(10), 9, "callback calls Lua")
end

do
  local f = ffi.cast("int (*)(int)", function (x) return x * x end)
  collectgarbage("collect")
  H.eq(f(4), 16, "callback survives GC")
end

do
  local f = ffi.cast("int (*)(int, int)", function (a, b) return a + b end)
  H.eq(f(2, 3), 5, "two-argument callback")
end

print("ffi/528_ffi_callback ok")
