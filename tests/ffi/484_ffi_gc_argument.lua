-- ffi/484_ffi_gc_argument.lua -- ffi.gc finalizers receive the cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F484Item { int x; double y; };
]]

do
  local seen
  local x = ffi.new("int[1]", {42})
  ffi.gc(x, function (p) seen = p[0] end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 42, "array argument")
end

do
  local seen
  local x = ffi.new("struct F484Item", {x = 3, y = 4.5})
  ffi.gc(x, function (p) seen = p.x + p.y end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 7.5, "struct argument")
end

do
  local seen
  local backing = ffi.new("int[1]", {9})
  local p = ffi.cast("int *", backing)
  ffi.gc(p, function (q) seen = q[0] end)
  p, backing = nil, nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 9, "pointer argument")
end

do
  local seen
  local x = ffi.new("int[1]", {5})
  ffi.gc(x, function (p)
    local q = ffi.cast("int *", p)
    seen = q[0]
  end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 5, "cast inside finalizer")
end

do
  local seen = 0
  local x = ffi.new("int[1]")
  ffi.gc(x, function () seen = seen + 1 end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 1, "one finalizer invocation")
end

print("ffi/484_ffi_gc_argument ok")
