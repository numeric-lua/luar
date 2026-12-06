-- ffi/502_ffi_string_binary.lua -- binary-safe ffi.string lengths.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local buf = ffi.new("char[4]", {65, 0, 66, 67})

do
  local s = ffi.string(buf, 4)
  H.eq(#s, 4, "explicit length")
  H.eq(s:byte(1), 65, "first byte")
  H.eq(s:byte(2), 0, "embedded NUL")
  H.eq(s:byte(4), 67, "last byte")
end

do H.eq(#ffi.string(buf, 1), 1, "length one") end
do H.eq(#ffi.string(buf), 1, "default stops at NUL") end

do
  local p = ffi.cast("char *", buf) + 2
  H.eq(ffi.string(p, 2), "BC", "pointer offset")
end

do
  H.eq(ffi.string(buf, 0), "", "zero length")
end

print("ffi/502_ffi_string_binary ok")
