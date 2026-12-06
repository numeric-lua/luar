-- ffi/489_ffi_metatype_errors.lua -- metatype argument/type diagnostics.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F489Item { int x; };
]]

do
  H.raises(function () ffi.metatype("int", {}) end,
           "only struct/union")
end

do
  H.raises(function () ffi.metatype("int[3]", {}) end,
           "only struct/union")
end

do
  H.raises(function () ffi.metatype("int *", {}) end,
           "only struct/union")
end

do
  H.raises(function () ffi.metatype("struct F489Item", 5) end,
           "table expected")
end

do
  ffi.cdef "struct F489Dup { int y; };"
  local ok1 = pcall(ffi.metatype, "struct F489Dup", {})
  local ok2 = pcall(ffi.metatype, "struct F489Dup", {})
  H.eq(ok1, true, "first empty metatype")
  H.eq(ok2, false, "duplicate metatype rejected")
end

print("ffi/489_ffi_metatype_errors ok")
