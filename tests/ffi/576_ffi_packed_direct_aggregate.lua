-- ffi/576_ffi_packed_direct_aggregate.lua -- aggregate/pointer returns from
-- packed-argument callbacks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F576P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F576P", {1, 2})

do
  local f = ffi.callback("struct F576P (struct F576P)",
                         function (v) return ffi.new("struct F576P", {v.i, v.c}) end)
  local r = f(p)
  H.eq(r.c, 2, "struct return c")
  H.eq(r.i, 1, "struct return i")
end

do
  local f = ffi.callback("struct F576P (struct F576P)",
                         function (v) return v end)
  local r = f(p)
  H.eq(r.c, 1, "identity c")
  H.eq(r.i, 2, "identity i")
end

do
  local f = ffi.callback("int * (struct F576P)",
                         function () return ffi.cast("int *", 0) end)
  H.eq(f(p), nil, "null pointer return")
end

do
  local arr = ffi.new("int[1]", {7})
  local f = ffi.callback("int * (struct F576P)", function () return arr end)
  H.eq(f(p)[0], 7, "array pointer return")
end

do
  local f = ffi.callback("struct F576P (struct F576P)",
                         function () error("agg576") end)
  local r = f(p)
  H.eq(r.c, 0, "error aggregate zeroed")
  H.check(ffi.callback_error():find("agg576", 1, true) ~= nil, "error report")
end

print("ffi/576_ffi_packed_direct_aggregate ok")
