-- ffi/473_ffi_layout_errors.lua -- sizeof/alignof/offsetof diagnostics.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F473Incomplete;
struct F473Bits { unsigned a : 3; unsigned b : 5; };
]]

do
  local ok = pcall(ffi.sizeof, "int (int)")
  H.eq(ok, false, "sizeof function rejected")
end

do
  local ok = pcall(ffi.sizeof, "struct F473Incomplete")
  H.eq(ok, false, "sizeof incomplete rejected")
end

do
  local ok = pcall(ffi.alignof, "int (int)")
  H.eq(ok, false, "alignof function rejected")
end

do
  H.eq(ffi.offsetof("struct F473Bits", "missing"), nil,
       "offsetof missing field returns nil")
end

do
  local off, bit, width = ffi.offsetof("struct F473Bits", "a")
  H.eq(off, 0, "bitfield byte offset")
  H.eq(bit, 0, "bitfield bit offset")
  H.eq(width, 3, "bitfield width")
end

print("ffi/473_ffi_layout_errors ok")
