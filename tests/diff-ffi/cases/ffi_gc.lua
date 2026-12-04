-- diff-ffi/ffi_gc.lua -- finalizer replacement, clearing and identity.
local ffi = require("ffi")
local function drain () collectgarbage("collect"); collectgarbage("collect") end
local count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, function () count = count + 10 end)
  p = nil
end
drain()
print("replace", count)
count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, nil)
  p = nil
end
drain()
print("clear", count)
count = 0
do
  local p = ffi.new("int[1]")
  ffi.gc(p, function () count = count + 1 end)
  ffi.gc(p, nil)
  ffi.gc(p, function () count = count + 10 end)
  p = nil
end
drain()
print("rearm", count)
local same = ffi.new("int[1]")
print("identity", rawequal(ffi.gc(same, function () end), same))
print("clear identity", rawequal(ffi.gc(same, nil), same))
print("struct value", pcall(function () return ffi.gc(ffi.new("struct { int x; }"), function () end) end) and true or false)
print("table", pcall(function () return ffi.gc({}, function () end) end) and true or false)
