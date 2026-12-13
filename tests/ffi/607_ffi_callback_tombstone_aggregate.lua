-- ffi/607_ffi_callback_tombstone_aggregate.lua -- retired aggregate returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
union F607U { int i; double d; };
struct F607S { int a; int b; };
]]

do
  local f = ffi.callback("union F607U (void)",
                         function () return ffi.new("union F607U", {i = 7}) end)
  local cf = ffi.cast("union F607U (*)(void)", f)
  f:free()
  local u = cf()
  H.eq(u.i, 0, "union tombstone")
end

do
  local f = ffi.callback("struct F607S (void)",
                         function () return ffi.new("struct F607S", {1, 2}) end)
  local cf = ffi.cast("struct F607S (*)(void)", f)
  f:free()
  local s = cf()
  H.eq(s.a, 0, "struct tombstone a")
  H.eq(s.b, 0, "struct tombstone b")
end

do
  local f = ffi.callback("long long (void)", function () return 9 end)
  local cf = ffi.cast("long long (*)(void)", f)
  f:free()
  H.eq(cf(), 0, "int64 tombstone")
end

do
  local f = ffi.callback("double (void)", function () return 1.5 end)
  local cf = ffi.cast("double (*)(void)", f)
  f:free()
  H.eq(cf(), 0, "double tombstone")
end

do
  local f = ffi.callback("int (void)", function () return 1 end)
  f:free()
  H.raises(function () return f() end, "already freed")
end

print("ffi/607_ffi_callback_tombstone_aggregate ok")
