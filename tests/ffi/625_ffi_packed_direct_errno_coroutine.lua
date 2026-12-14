-- ffi/625_ffi_packed_direct_errno_coroutine.lua -- direct packed callback errno
-- from a coroutine.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F625P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F625P", {1, 2})
local f = ffi.callback("int (struct F625P)", function ()
  ffi.errno(88)
  return 1
end)

do
  local co = coroutine.create(function ()
    local r = f(p)
    return r, ffi.errno()
  end)
  local ok, r, e = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(r, 1, "direct callback result")
  H.eq(e, 88, "errno inside coroutine")
end

do H.eq(ffi.errno(), 88, "errno after coroutine") end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local g = ffi.callback("int (struct F625P)", function (v)
    ffi.errno(12)
    return v.c
  end)
  local co = coroutine.wrap(function () return g(p), ffi.errno() end)
  local r, e = co()
  H.eq(r, 1, "second coroutine result")
  H.eq(e, 12, "second coroutine errno")
  g:free()
end

do
  local h = ffi.callback("int (struct F625P)", function () return 3 end)
  H.eq(h(p), 3, "new callback")
  h:free()
end

print("ffi/625_ffi_packed_direct_errno_coroutine ok")
