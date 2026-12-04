-- tests/ffi/470_ffi_vararg_shapes.lua -- snprintf varargs with mixed shapes,
-- repeated calls and truncation.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/470_ffi_vararg_shapes: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")

ffi.cdef[[
int snprintf (char *buf, size_t size, const char *fmt, ...);
]]

local buf = ffi.new("char[64]")
local function call (size, fmt, ...)
  ffi.fill(buf, 64, 0x5a)
  local r = ffi.C.snprintf(buf, size, fmt, ...)
  return r, ffi.string(buf)
end
local function hex (s)
  local t = {}
  for i = 1, #s do t[#t + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(t, " ")
end

-- Varying argument counts, from none to three.
local r, s = call(64, "plain")
H.eq(tonumber(r), 5, "no variadic arguments: return value")
H.eq(s, "plain", "no variadic arguments: output")
r, s = call(64, "%d", ffi.cast("int", -42))
H.eq(tonumber(r), 3)
H.eq(s, "-42", "one integer argument")
r, s = call(64, "%d:%d", ffi.cast("int", 7), ffi.cast("int", 8))
H.eq(tonumber(r), 3)
H.eq(s, "7:8", "two integer arguments")
r, s = call(64, "%s/%d/%s", "a", ffi.cast("int", 3), "b")
H.eq(tonumber(r), 5)
H.eq(s, "a/3/b", "three mixed arguments")

-- Integer widths round-trip through the variadic slots.
r, s = call(64, "%d %lld %llu", ffi.cast("int", -1),
            ffi.cast("long long", 9000000000),
            ffi.cast("unsigned long long", 18000000000))
H.eq(s, "-1 9000000000 18000000000", "int, long long and unsigned long long")
H.eq(tonumber(r), #s, "return value is the formatted length")
r, s = call(64, "%c%c", ffi.cast("int", 76), ffi.cast("int", 82))
H.eq(s, "LR", "characters from int casts")

-- A cast double and a plain Lua number both occupy a double slot.
r, s = call(64, "%.3f %.1f", ffi.cast("double", 2.5), 1.25)
H.eq(s, "2.500 1.2", "cast double and promoted Lua number")
H.eq(tonumber(r), #s)

-- String and pointer arguments.
local msg = ffi.new("char[8]", "luar")
r, s = call(64, "%s", msg)
H.eq(s, "luar", "array argument for %s")
r, s = call(64, "%s", ffi.cast("const char *", msg))
H.eq(s, "luar", "cast pointer argument for %s")
r, s = call(64, "%s", msg + 2)
H.eq(s, "ar", "interior pointer argument for %s")
r, s = call(64, "%s", "literal")
H.eq(s, "literal", "Lua string argument for %s")

-- Repeated calls reuse the buffer and pick up the new format.
r, s = call(64, "%d-%s", ffi.cast("int", 5), "x")
H.eq(s, "5-x", "first call of a repeated format")
r, s = call(64, "%d-%s", ffi.cast("int", 6), "y")
H.eq(s, "6-y", "second call of a repeated format")

-- Exact buffer layout: a short output is NUL-terminated and leaves the
-- sentinel tail alone.
r, s = call(64, "%s", "hi")
H.eq(tonumber(r), 2)
H.eq(hex(ffi.string(buf, 5)), "68 69 00 5a 5a", "output plus sentinel tail")

-- Truncation always returns the untruncated length.
r, s = call(4, "%s", "abcdefgh")
H.eq(tonumber(r), 8, "truncated call returns the full length")
H.eq(s, "abc", "size 4 keeps three characters plus the NUL")
r, s = call(1, "%s", "abcdefgh")
H.eq(tonumber(r), 8)
H.eq(s, "", "size 1 writes only the NUL")
H.eq(hex(ffi.string(buf, 4)), "00 5a 5a 5a", "the rest of the buffer is untouched")
r, s = call(7, "%d", ffi.cast("int", 12345678))
H.eq(tonumber(r), 8)
H.eq(s, "123456", "a truncated integer conversion")

-- Size 0 writes nothing but still reports the required length.
r = call(0, "%s", "abcdefgh")
H.eq(tonumber(r), 8, "size 0 reports the full length")
H.eq(hex(ffi.string(buf, 4)), "5a 5a 5a 5a", "size 0 leaves the buffer alone")

-- Exactly fitting the buffer keeps every character and the NUL.
r, s = call(9, "%s", "abcdefgh")
H.eq(tonumber(r), 8)
H.eq(s, "abcdefgh", "a buffer of length + 1 fits exactly")

-- Four mixed shapes in a single call.
r, s = call(64, "%s=%d (%s) %.2f", "k", ffi.cast("int", 3), "v",
            ffi.cast("double", 1.5))
H.eq(s, "k=3 (v) 1.50", "mixed shapes in one variadic call")
H.eq(tonumber(r), #s)

print("ffi/470_ffi_vararg_shapes ok")
