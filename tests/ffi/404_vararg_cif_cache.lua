-- tests/ffi/404_vararg_cif_cache.lua -- several variadic shapes on one function.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/404_vararg_cif_cache: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
ffi.cdef[[int snprintf(char *buf, size_t n, const char *fmt, ...);]]
local buffer = ffi.new("char[?]", 128)

local function format (...)
  local written = ffi.C.snprintf(buffer, 128, ...)
  return ffi.string(buffer), written
end

-- Shape A, shape B, then shape A again: the cached cif must be replaced and
-- then reused without mixing argument types.
local text, written = format("%.1f", 1.5)
H.eq(text, "1.5")
H.eq(written, 3)

text, written = format("%d %s", ffi.cast("int", 7), "hi")
H.eq(text, "7 hi")
H.eq(written, 4)

text, written = format("%.1f", 2.5)
H.eq(text, "2.5")
H.eq(written, 3)

-- More shapes in a row exercise the single-entry replacement path.
for index = 1, 8 do
  text = format("%d", ffi.cast("int", index))
  H.eq(text, tostring(index))
end

-- Alternate two shapes many times: both stay cached instead of paying a
-- fresh ffi_prep_cif_var on every switch.
for index = 1, 50 do
  if index % 2 == 0 then
    text = format("%.1f", 1.5)
    H.eq(text, "1.5")
  else
    text = format("%d", ffi.cast("int", 7))
    H.eq(text, "7")
  end
end

-- Function with no variadic part keeps working after the cached shapes.
ffi.cdef[[size_t strlen(const char *s);]]
H.eq(tonumber(ffi.C.strlen("abcd")), 4)

print("ffi/404_vararg_cif_cache ok")
