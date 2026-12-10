-- ffi/532_ffi_callback_struct_return.lua -- callback returning a struct.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F532S { int x; int y; };
struct F532Big { int a; int b; int c; int d; };
]]

do
  local f = ffi.cast("struct F532S (*)(void)",
                     function () return ffi.new("struct F532S", {1, 2}) end)
  local s = f()
  H.eq(s.x, 1, "struct return x")
  H.eq(s.y, 2, "struct return y")
end

do
  local f = ffi.cast("struct F532S (*)(int)",
                     function (v) return ffi.new("struct F532S", {v, v + 1}) end)
  local s = f(5)
  H.eq(s.x, 5, "argument struct return x")
  H.eq(s.y, 6, "argument struct return y")
end

do
  local f = ffi.cast("struct F532S (*)(void)",
                     function () return ffi.new("struct F532S", {3, 4}) end)
  H.eq(f().x, 3, "repeat first")
  H.eq(f().y, 4, "repeat second")
end

do
  local f = ffi.cast("struct F532Big (*)(void)",
                     function () return ffi.new("struct F532Big", {1, 2, 3, 4}) end)
  local b = f()
  H.eq(b.a, 1, "big first")
  H.eq(b.d, 4, "big last")
end

do
  local f = ffi.cast("struct F532S (*)(struct F532S *)",
                     function (p) return ffi.new("struct F532S", {p.x, p.y}) end)
  local s = f(ffi.new("struct F532S", {8, 9}))
  H.eq(s.x, 8, "pointer input x")
  H.eq(s.y, 9, "pointer input y")
end

print("ffi/532_ffi_callback_struct_return ok")
