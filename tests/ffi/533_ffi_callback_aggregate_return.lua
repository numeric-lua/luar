-- ffi/533_ffi_callback_aggregate_return.lua -- union/nested struct returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
union F533U { int i; double d; };
struct F533Inner { int a; };
struct F533Outer { struct F533Inner inner; int arr[2]; };
]]

do
  local f = ffi.cast("union F533U (*)(void)",
                     function () return ffi.new("union F533U", {i = 5}) end)
  H.eq(f().i, 5, "union return")
end

do
  local f = ffi.cast("struct F533Outer (*)(void)",
                     function () return ffi.new("struct F533Outer", {{1}, {2, 3}}) end)
  local o = f()
  H.eq(o.inner.a, 1, "nested return")
  H.eq(o.arr[0], 2, "array return first")
  H.eq(o.arr[1], 3, "array return last")
end

do
  local f = ffi.cast("struct F533Outer (*)(int)",
                     function (v) return ffi.new("struct F533Outer", {{v}, {v + 1}}) end)
  H.eq(f(7).inner.a, 7, "argument nested return")
end

do
  local f = ffi.cast("struct F533Inner (*)(void)",
                     function () return ffi.new("struct F533Inner", {9}) end)
  H.eq(f().a, 9, "repeat first")
  H.eq(f().a, 9, "repeat second")
end

do
  local f = ffi.cast("union F533U (*)(union F533U)",
                     function (u) return ffi.new("union F533U", {i = u.i * 2}) end)
  H.eq(f(ffi.new("union F533U", {i = 4})).i, 8, "union in/out")
end

print("ffi/533_ffi_callback_aggregate_return ok")
