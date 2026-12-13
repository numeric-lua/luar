-- ffi/608_ffi_packed_callback_coroutine.lua -- callbacks across coroutines.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F608P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F608P", {1, 2})
local f = ffi.callback("int (struct F608P, int)",
                       function (v, n) return v.c + v.i + n end)

do
  local co = coroutine.create(function () return f(p, 3) end)
  local ok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 6, "callback in coroutine")
end

do
  local co = coroutine.wrap(function ()
    coroutine.yield(f(p, 0))
    return f(p, 1)
  end)
  H.eq(co(), 3, "first yield")
  H.eq(co(), 4, "second resume")
end

do
  local function nested ()
    local inner = coroutine.wrap(function () return f(p, 2) end)
    return inner()
  end
  local outer = coroutine.wrap(nested)
  H.eq(outer(), 5, "nested coroutine")
end

do
  H.eq(f(p, 1), 4, "main thread after coroutines")
end

do
  f:free()
  H.eq(type(f), "cdata", "freed callback cdata")
end

print("ffi/608_ffi_packed_callback_coroutine ok")
