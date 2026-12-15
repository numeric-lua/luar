-- ffi/631_ffi_errno_aggregate.lua -- aggregate cdata is rejected by ffi.errno.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F631S { int a; int b; };
union F631U { int i; double d; };
]]

do
  ffi.errno(9)
  H.raises(function () ffi.errno(ffi.new("int[1]")) end,
           "errno must be a number")
  H.eq(ffi.errno(), 9, "array rejection preserves")
end

do
  H.raises(function () ffi.errno(ffi.new("struct F631S")) end,
           "errno must be a number")
  H.eq(ffi.errno(), 9, "struct rejection preserves")
end

do
  H.raises(function () ffi.errno(ffi.new("union F631U")) end,
           "errno must be a number")
  H.eq(ffi.errno(), 9, "union rejection preserves")
end

do
  H.raises(function () ffi.errno(ffi.cast("int *", 0)) end,
           "errno must be a number")
  H.eq(ffi.errno(), 9, "pointer rejection preserves")
end

do
  ffi.errno(ffi.cast("int", 4))
  H.eq(ffi.errno(), 4, "valid int still works")
end

print("ffi/631_ffi_errno_aggregate ok")
