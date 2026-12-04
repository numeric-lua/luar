-- tests/ffi/463_ffi_gc.lua -- ffi.gc replacement, clearing and identity.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/463_ffi_gc: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")
local function drain () collectgarbage("collect"); collectgarbage("collect") end

local count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, function () count = count + 10 end)
  p = nil
end
drain()
H.eq(count, 10, "replacement keeps only the last finalizer")

count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, nil)
  p = nil
end
drain()
H.eq(count, 0, "nil clears the finalizer")

count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, nil)
  ffi.gc(p, function () count = count + 10 end)
  p = nil
end
drain()
H.eq(count, 10, "re-arming after nil runs the new finalizer")

local same = ffi.new("int[1]")
H.check(rawequal(ffi.gc(same, function () end), same), "returns the cdata")
H.check(rawequal(ffi.gc(same, nil), same), "clear returns the cdata")
H.check(pcall(function () return ffi.gc(ffi.new("struct { int x; }"), function () end) end), "struct value accepted")
H.raises(function () ffi.gc(ffi.new("int[1]"), 5) end, "Lua function or C function")
H.raises(function () ffi.gc({}, function () end) end, "cdata expected")
print("ffi/463_ffi_gc ok")
