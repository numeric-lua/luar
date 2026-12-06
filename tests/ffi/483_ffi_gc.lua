-- ffi/483_ffi_gc.lua -- ffi.gc finalizer attach/replace/disable.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local n = 0
  local x = ffi.gc(ffi.new("int[1]"), function () n = n + 1 end)
  H.eq(n, 0, "finalizer not called while alive")
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(n, 1, "finalizer called once")
end

do
  local n = 0
  local x = ffi.gc(ffi.new("int[1]"), function () n = n + 1 end)
  ffi.gc(x, nil)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(n, 0, "detached finalizer not called")
end

do
  local first, second = 0, 0
  local x = ffi.gc(ffi.new("int[1]"), function () first = first + 1 end)
  ffi.gc(x, function () second = second + 1 end)
  x = nil
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(first, 0, "replaced finalizer not called")
  H.eq(second, 1, "replacement finalizer called")
end

do
  local n = 0
  local x = ffi.gc(ffi.new("int[1]"), function () n = n + 1 end)
  H.eq(ffi.gc(x, nil), x, "gc returns cdata")
  x = nil
  collectgarbage("collect")
  H.eq(n, 0, "disable after attach")
end

do
  local n = 0
  for _ = 1, 10 do
    local x = ffi.gc(ffi.new("int[1]"), function () n = n + 1 end)
    x = nil
  end
  collectgarbage("collect")
  collectgarbage("collect")
  H.eq(n, 10, "ten finalizers")
end

print("ffi/483_ffi_gc ok")
