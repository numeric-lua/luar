-- ffi/531_ffi_callback_aggregates.lua -- callbacks with aggregate arguments.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F531S { int x; };
union F531U { int i; double d; };
]]

do
  local f = ffi.cast("int (*)(struct F531S *)", function (p) return p.x end)
  local s = ffi.new("struct F531S", {7})
  H.eq(f(s), 7, "struct pointer")
end

do
  local f = ffi.cast("int (*)(struct F531S)", function (v) return v.x end)
  local s = ffi.new("struct F531S", {8})
  H.eq(f(s), 8, "struct by value")
end

do
  local f = ffi.cast("int (*)(union F531U *)", function (p) return p.i end)
  local u = ffi.new("union F531U", {i = 9})
  H.eq(f(u), 9, "union pointer")
end

do
  local f = ffi.cast("int (*)(int, int, int)", function (a, b, c) return a + b + c end)
  H.eq(f(1, 2, 3), 6, "three arguments")
end

do
  local arr = ffi.new("int[1]", {7})
  local f = ffi.cast("int *(*)(void)", function () return arr end)
  H.eq(f()[0], 7, "pointer return")
end

print("ffi/531_ffi_callback_aggregates ok")
