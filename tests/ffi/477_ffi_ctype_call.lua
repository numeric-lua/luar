-- ffi/477_ffi_ctype_call.lua -- calling ctype objects constructs cdata.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F477Item { int x; int y; };
]]

do
  local ct = ffi.typeof("struct F477Item")
  local s = ct(3, 4)
  H.eq(s.x, 3, "struct positional x")
  H.eq(s.y, 4, "struct positional y")
end

do
  local ct = ffi.typeof("struct F477Item")
  local s = ct({x = 5, y = 6})
  H.eq(s.x, 5, "struct table x")
  H.eq(s.y, 6, "struct table y")
end

do
  local ct = ffi.typeof("int[3]")
  local a = ct({1, 2, 3})
  H.eq(a[0], 1, "array first")
  H.eq(a[2], 3, "array last")
end

do
  local ct = ffi.typeof("int *")
  local p = ct(ffi.cast("int *", 0))
  H.eq(p, nil, "pointer null")
end

do
  local ct = ffi.typeof("struct F477Item")
  H.raises(function () ct("bad") end, "cannot convert")
end

print("ffi/477_ffi_ctype_call ok")
