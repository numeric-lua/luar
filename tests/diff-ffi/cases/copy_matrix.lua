-- diff-ffi/copy_matrix.lua -- ffi.copy between arrays, strings and cdata:
-- explicit and implicit lengths, disjoint buffers and zero lengths.
local ffi = require("ffi")
local function hex (s)
  local t = {}
  for i = 1, #s do t[#t + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(t, " ")
end

local dst = ffi.new("uint8_t[16]",
  {0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa,
   0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa})
local src = ffi.new("uint8_t[8]", {1, 2, 3, 4, 5, 6, 7, 8})
print(select("#", ffi.copy(dst, src, 8)))
print(hex(ffi.string(dst, 16)))

-- Disjoint ranges inside one buffer: dst[8..11] <- dst[0..3].
ffi.copy(dst + 8, dst, 4)
print(hex(ffi.string(dst, 16)))

-- Zero lengths leave the destination untouched.
ffi.copy(dst, src, 0)
ffi.copy(dst, "abc", 0)
print(hex(ffi.string(dst, 16)))
local z1 = ffi.new("char[0]")
local z2 = ffi.new("char[0]")
print((pcall(function () ffi.copy(z1, z2, 0) end)))

-- A string source has an implicit length that includes the trailing NUL.
local sd = ffi.new("char[8]", {0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48})
ffi.copy(sd, "abc")
print(hex(ffi.string(sd, 8)))
-- Explicit string lengths copy exactly that many bytes (no implicit NUL).
ffi.copy(sd, "xy", 2)
print(hex(ffi.string(sd, 8)))
ffi.copy(sd, "pq", 3)
print(hex(ffi.string(sd, 8)))
-- Embedded NUL bytes are copied, not treated as terminators.
ffi.copy(sd, "a\0b", 3)
print(hex(ffi.string(sd, 8)))

-- cdata pointer source and destination, explicit lengths only.
local pd = ffi.new("uint8_t[8]")
local ps = ffi.new("uint8_t[8]", {0x10, 0x20, 0x30, 0x40, 0x50, 0x60, 0x70, 0x80})
local pp = ffi.cast("uint8_t *", ps)
ffi.copy(pd, pp, 4)
print(hex(ffi.string(pd, 8)))
ffi.copy(ffi.cast("uint8_t *", pd) + 4, pp + 2, 4)
print(hex(ffi.string(pd, 8)))

-- Explicit ffi.sizeof length between typed arrays.
local ints = ffi.new("int[2]", {7, 8})
local out = ffi.new("int[2]")
ffi.copy(out, ints, ffi.sizeof(ints))
print(out[0], out[1])

-- nil is accepted only for a zero-length cdata copy.
print((pcall(function () ffi.copy(dst, nil, 0) end)))

-- A cdata source always needs an explicit length.
print((pcall(function () ffi.copy(dst, src) end)))
print((pcall(function () ffi.copy(dst, ffi.cast("uint8_t *", src)) end)))

-- Invalid destinations.
print((pcall(function () ffi.copy("x", "y", 1) end)))
print((pcall(function () ffi.copy(42, "y", 1) end)))

-- Invalid sources.
print((pcall(function () ffi.copy(dst, 42, 1) end)))
print((pcall(function () ffi.copy(dst, {}, 1) end)))
print((pcall(function () ffi.copy(dst, {}, 0) end)))

-- Invalid length arguments.
print((pcall(function () ffi.copy(dst, "abc", "2") end)))
print((pcall(function () ffi.copy(dst, "abc", {}) end)))

-- Scalar cdata is neither a pointer nor an array.
print((pcall(function () ffi.copy(dst, ffi.new("int", 5), 4) end)))
print((pcall(function () ffi.copy(ffi.new("int", 5), "x", 1) end)))

-- ffi.copy returns no values.
print(select("#", ffi.copy(dst, "z", 1)))
