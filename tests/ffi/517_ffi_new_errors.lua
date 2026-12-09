-- ffi/517_ffi_new_errors.lua -- ffi.new initializer diagnostics.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F517Item { int x; };
]]

do
  H.raises(function () ffi.new("int", {}) end, "convert table")
end

do
  H.raises(function () ffi.new("int[2]", {1, 2, 3}) end,
           "initializer too long")
end

do
  local v = ffi.new("struct F517Item", {z = 1})
  H.eq(v.x, 0, "unknown field ignored")
end

do
  H.raises(function () ffi.new("int[2]", "x") end, "cannot initialize")
end

do
  local a = ffi.new("int[2]", {4, 5})
  H.eq(a[0], 4, "valid first")
  H.eq(a[1], 5, "valid second")
end

print("ffi/517_ffi_new_errors ok")
