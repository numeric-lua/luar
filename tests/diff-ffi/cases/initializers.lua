-- diff-ffi/initializers.lua -- ffi.new initializer tables.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function dump (label, t, count)
  local out = {}
  for i = 0, count - 1 do out[#out + 1] = n(t[i]) end
  print(label, table.concat(out, ","))
end

ffi.cdef[[struct S { int a; int b; int arr[2]; };]]
dump("seq", ffi.new("int[4]", {1, 2}), 4)
dump("explicit", ffi.new("int[4]", {[0] = 7, [2] = 9}), 4)
dump("explicit1", ffi.new("int[4]", {[1] = 7, [3] = 9}), 4)
local nested = ffi.new("int[2][3]", {{1, 2, 3}, {4, 5, 6}})
print("nested", n(nested[0][0]), n(nested[0][2]), n(nested[1][0]),
  n(nested[1][2]))
local s = ffi.new("struct S", {b = 5, arr = {7, 8}})
print("struct", n(s.a), n(s.b), n(s.arr[0]), n(s.arr[1]))
dump("vla", ffi.new("int[?]", 3, {1, 2, 3}), 3)
print("overflow", pcall(function () ffi.new("int[4]", {1, 2, 3, 4, 5}) end)
  and "ok" or "err")
