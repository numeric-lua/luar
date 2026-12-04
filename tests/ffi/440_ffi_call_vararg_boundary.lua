-- ffi/440_ffi_call_vararg_boundary.lua -- stack/heap argument-array
-- boundary in ffi_call_cdata.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int snprintf(char *buf, size_t size, const char *fmt, ...);
]]

local function int (n) return ffi.cast("int", n) end

do
  local b = ffi.new("char[64]")
  local n = ffi.C.snprintf(b, 64, "%d %d %d %d %d",
                           int(1), int(2), int(3), int(4), int(5))
  H.eq(n, 9, "eight-argument length")
  H.eq(ffi.string(b), "1 2 3 4 5", "eight-argument text")
end

do
  local b = ffi.new("char[64]")
  local n = ffi.C.snprintf(b, 64, "%d %d %d %d %d %d",
                           int(1), int(2), int(3), int(4), int(5), int(6))
  H.eq(n, 11, "nine-argument length")
  H.eq(ffi.string(b), "1 2 3 4 5 6", "nine-argument text")
end

do
  local b = ffi.new("char[64]")
  local n = ffi.C.snprintf(b, 64, "%d %d %d %d %d %d %d %d",
                           int(1), int(2), int(3), int(4),
                           int(5), int(6), int(7), int(8))
  H.eq(n, 15, "eleven-argument length")
  H.eq(ffi.string(b), "1 2 3 4 5 6 7 8", "eleven-argument text")
end

do
  local b = ffi.new("char[32]")
  ffi.C.snprintf(b, 32, "%.1f", 1.5)
  H.eq(ffi.string(b), "1.5", "Lua number as double vararg")
end

do
  local b = ffi.new("char[4]")
  local n = ffi.C.snprintf(b, 4, "%s", "abcdef")
  H.eq(n, 6, "truncated return length")
  H.eq(ffi.string(b), "abc", "truncated output")
end

print("ffi/440_ffi_call_vararg_boundary ok")
