-- ffi/486_ffi_gc_metatype.lua -- ffi.gc interaction with metatype __gc.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local mt_count = 0
local mt = {
  __gc = function () mt_count = mt_count + 1 end,
}

local ct = ffi.metatype("struct F486Item { int x; }", mt)

do
  local x = ct()
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(mt_count, 1, "metatype __gc alone")
end

do
  local gc_count = 0
  local x = ffi.gc(ct(), function () gc_count = gc_count + 1 end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(gc_count, 1, "ffi.gc finalizer called")
  H.eq(mt_count, 1, "metatype __gc replaced")
end

do
  local seen
  local x = ffi.gc(ct(), function (p) seen = p.x end)
  x.x = 13
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(seen, 13, "finalizer access to struct")
end

do
  local gc_count = 0
  local x = ffi.gc(ct(), function () gc_count = gc_count + 1 end)
  ffi.gc(x, nil)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(gc_count, 0, "detached ffi.gc finalizer")
  H.eq(mt_count, 1, "metatype __gc not restored after detach")
end

do
  local gc_count = 0
  local x = ffi.gc(ct(), function () gc_count = gc_count + 1 end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(gc_count, 1, "single ffi.gc invocation")
end

print("ffi/486_ffi_gc_metatype ok")
