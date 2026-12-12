-- ffi/587_ffi_packed_set_release.lua -- set releases packed callback receivers.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F587P { char c; int i; } __attribute__((packed));
]]

local finalized = 0
local p = ffi.new("struct F587P", {1, 2})
local f = ffi.callback("int (struct F587P)", function (v) return v.c end)

do
  local holder = ffi.gc(ffi.new("int[1]"), function () finalized = finalized + 1 end)
  f:set(function (v) return v.c + holder[0] end)
  H.eq(f(p), 1, "old packed receiver")
end

do
  f:set(function (v) return v.i end)
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(finalized, 1, "old packed receiver released")
  H.eq(f(p), 2, "new packed receiver")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local g = ffi.callback("int (struct F587P)", function (v) return v.c + v.i end)
  H.eq(g(p), 3, "new packed callback")
  g:free()
end

do
  collectgarbage("collect")
  H.eq(finalized, 1, "finalizer once")
end

print("ffi/587_ffi_packed_set_release ok")
