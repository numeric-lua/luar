-- ffi/516_ffi_offsetof_types.lua -- offsetof only accepts struct/union.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F516Item { int a; int b; };
]]

do
  H.raises(function () ffi.offsetof("int[4]", 0) end, "struct or union")
end

do
  H.raises(function () ffi.offsetof("int", "a") end, "struct or union")
end

do
  H.raises(function () ffi.offsetof("int *", "a") end, "struct or union")
end

do
  H.raises(function () ffi.offsetof("int (int)", "a") end, "struct or union")
end

do
  H.eq(ffi.offsetof("struct F516Item", "b"), 4, "valid struct offset")
end

print("ffi/516_ffi_offsetof_types ok")
