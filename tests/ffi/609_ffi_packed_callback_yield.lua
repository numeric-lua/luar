-- ffi/609_ffi_packed_callback_yield.lua -- yielding inside a callback is a
-- C-boundary error and is contained like any callback error.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F609P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F609P", {1, 2})
local f = ffi.callback("int (struct F609P)", function ()
  coroutine.yield(7)
  return 1
end)
ffi.callback_error()

local co = coroutine.create(function () return f(p) end)

do
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume completes")
  H.eq(r, 0, "yield error becomes zero")
end

do
  H.check(ffi.callback_error():find("yield across a C-call boundary", 1, true) ~= nil,
          "yield error reported")
end

do
  f:set(function (v) return v.c + v.i end)
  H.eq(f(p), 3, "callback after yield error")
end

do
  H.eq(coroutine.status(co), "dead", "coroutine finished")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

print("ffi/609_ffi_packed_callback_yield ok")
