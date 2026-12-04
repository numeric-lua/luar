-- tests/ffi/479_ffi_copy.lua -- ffi.copy between arrays, strings and cdata
-- pointers: explicit and implicit lengths, disjoint buffers, zero lengths
-- and error paths.  Every copy here uses disjoint source/destination
-- ranges; ffi.copy is memcpy-like, so overlapping ranges are undefined.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function hex (s)
  local t = {}
  for i = 1, #s do t[#t + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(t, " ")
end

-- array -> array with an explicit length; no return values.
local dst = ffi.new("uint8_t[12]",
  {0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa,
   0xaa, 0xaa, 0xaa, 0xaa, 0xaa, 0xaa})
local src = ffi.new("uint8_t[6]", {1, 2, 3, 4, 5, 6})
H.eq(select("#", ffi.copy(dst, src, 6)), 0, "copy returns no values")
H.eq(hex(ffi.string(dst, 12)),
     "01 02 03 04 05 06 aa aa aa aa aa aa", "array copy")
ffi.copy(dst, src + 4, 2)
H.eq(hex(ffi.string(dst, 12)),
     "05 06 03 04 05 06 aa aa aa aa aa aa",
     "partial copy writes only the given length")
ffi.copy(dst + 6, src + 3, 3)
H.eq(hex(ffi.string(dst, 12)),
     "05 06 03 04 05 06 04 05 06 aa aa aa", "copy to interior destination")

-- Disjoint ranges inside one buffer: [8,12) <- [4,8), then [0,4) <- [8,12).
local buf = ffi.new("uint8_t[12]",
  {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11})
ffi.copy(buf + 8, buf + 4, 4)
H.eq(hex(ffi.string(buf, 12)),
     "00 01 02 03 04 05 06 07 04 05 06 07", "disjoint same-buffer copy")
ffi.copy(buf, buf + 8, 4)
H.eq(hex(ffi.string(buf, 12)),
     "04 05 06 07 04 05 06 07 04 05 06 07",
     "disjoint same-buffer copy back")

-- String source: the implicit length copies the trailing NUL.
local sd = ffi.new("char[8]",
  {0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48})
ffi.copy(sd, "abc")
H.eq(hex(ffi.string(sd, 8)),
     "61 62 63 00 45 46 47 48", "implicit string length includes NUL")
ffi.copy(sd, "xy", 2)
H.eq(hex(ffi.string(sd, 8)),
     "78 79 63 00 45 46 47 48", "explicit string length copies no NUL")
ffi.copy(sd, "pq", 3)
H.eq(hex(ffi.string(sd, 8)),
     "70 71 00 00 45 46 47 48", "explicit string length can include NUL")
ffi.copy(sd, "abc", 3)
H.eq(hex(ffi.string(sd, 8)),
     "61 62 63 00 45 46 47 48", "explicit length equal to string length")
ffi.copy(sd, "a\0b", 3)
H.eq(hex(ffi.string(sd, 8)),
     "61 00 62 00 45 46 47 48", "embedded NUL is copied")
ffi.copy(sd, "zz", 0)
H.eq(hex(ffi.string(sd, 8)),
     "61 00 62 00 45 46 47 48", "zero-length string copy does not write")

-- cdata pointer source and destination (explicit length only).
local pd = ffi.new("uint8_t[8]")
local ps = ffi.new("uint8_t[8]",
  {0x10, 0x20, 0x30, 0x40, 0x50, 0x60, 0x70, 0x80})
local pp = ffi.cast("uint8_t *", ps)
ffi.copy(pd, pp, 4)
H.eq(hex(ffi.string(pd, 8)), "10 20 30 40 00 00 00 00",
     "pointer source copy")
ffi.copy(ffi.cast("uint8_t *", pd) + 4, pp + 2, 4)
H.eq(hex(ffi.string(pd, 8)), "10 20 30 40 30 40 50 60",
     "pointer destination copy")

-- Typed arrays and an explicit ffi.sizeof length.
local ints = ffi.new("int[2]", {7, 8})
local out = ffi.new("int[2]")
ffi.copy(out, ints, ffi.sizeof(ints))
H.eq(out[0], 7, "int array copy element 0")
H.eq(out[1], 8, "int array copy element 1")

-- Zero lengths, including zero-sized arrays and a nil source.
local before = hex(ffi.string(dst, 12))
ffi.copy(dst, src, 0)
ffi.copy(dst, "abc", 0)
ffi.copy(dst, nil, 0)
H.eq(hex(ffi.string(dst, 12)), before, "zero-length copies do not write")
local z1 = ffi.new("char[0]")
local z2 = ffi.new("char[0]")
H.eq(ffi.sizeof(z1), 0, "zero-sized destination")
ffi.copy(z1, z2, 0)
ffi.copy(z1, "", 0)
H.eq(select("#", ffi.copy(z1, nil, 0)), 0, "zero-length nil source")

-- Error paths.  These all fail before any memory is touched.
H.raises(function () ffi.copy(dst, src) end, "length required",
         "cdata source needs an explicit length")
H.raises(function () ffi.copy(dst, ffi.cast("uint8_t *", src)) end,
         "length required", "pointer source needs an explicit length")
H.raises(function () ffi.copy(dst, src, -1) end, "negative copy length")
H.raises(function () ffi.copy(dst, "abc", -1) end, "negative copy length")
H.raises(function () ffi.copy(dst, src, 13) end,
         "destination length out of bounds")
H.raises(function () ffi.copy(dst, src, 7) end,
         "source length out of bounds")
H.raises(function () ffi.copy(ffi.new("char[3]"), "abc") end,
         "destination length out of bounds",
         "implicit NUL does not fit a char[3]")
H.raises(function () ffi.copy(dst, "abc", 5) end,
         "source string is shorter")
H.raises(function () ffi.copy("x", "y", 1) end, "cdata expected")
H.raises(function () ffi.copy(42, "y", 1) end, "cdata expected")
H.raises(function () ffi.copy(dst, 42, 1) end, "cdata expected")
H.raises(function () ffi.copy(dst, {}, 1) end, "cdata expected")
H.raises(function () ffi.copy(dst, {}, 0) end, "cdata expected")
H.raises(function () ffi.copy(dst, ffi.new("int", 5), 4) end,
         "expected a pointer or array", "scalar cdata source")
H.raises(function () ffi.copy(ffi.new("int", 5), "x", 1) end,
         "expected a pointer or array", "scalar cdata destination")
H.raises(function () ffi.copy(dst, "abc", "2") end, "must be a number")
H.raises(function () ffi.copy(dst, "abc", {}) end, "must be a number")
H.raises(function ()
  ffi.copy(ffi.cast("char *", 0), "x", 1)
end, "NULL destination pointer")
H.raises(function ()
  ffi.copy(dst, ffi.cast("char *", 0), 1)
end, "NULL source pointer")
-- NULL is only accepted when nothing is copied.
ffi.copy(ffi.cast("char *", 0), "x", 0)
ffi.copy(dst, ffi.cast("char *", 0), 0)
H.eq(hex(ffi.string(dst, 12)), before, "zero-length NULL copies are no-ops")

print("ffi/479_ffi_copy ok")
