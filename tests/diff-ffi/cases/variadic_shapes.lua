-- diff-ffi/variadic_shapes.lua -- variadic snprintf calls with mixed shapes.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
int snprintf (char *buf, size_t size, const char *fmt, ...);
]]

local buf = ffi.new("char[64]")
local function call (size, fmt, ...)
  ffi.fill(buf, 64, 0x5a)
  local r = ffi.C.snprintf(buf, size, fmt, ...)
  return r, ffi.string(buf)
end

-- Varying argument counts.
local r, s = call(64, "plain")
print("count0", n(r), s)
r, s = call(64, "%d", ffi.cast("int", -42))
print("count1", n(r), s)
r, s = call(64, "%d:%d", ffi.cast("int", 7), ffi.cast("int", 8))
print("count2", n(r), s)
r, s = call(64, "%s/%d/%s", "a", ffi.cast("int", 3), "b")
print("count3", n(r), s)

-- Integer and floating-point shapes.
r, s = call(64, "%d %lld %llu", ffi.cast("int", -1),
            ffi.cast("long long", 9000000000),
            ffi.cast("unsigned long long", 18000000000))
print("ints", n(r), s)
r, s = call(64, "%.3f %.1f", ffi.cast("double", 2.5), 1.25)
print("doubles", n(r), s)
r, s = call(64, "%c%c", ffi.cast("int", 76), ffi.cast("int", 82))
print("chars", n(r), s)

-- Strings and pointers.
local msg = ffi.new("char[8]", "luar")
r, s = call(64, "%s", msg)
print("array", n(r), s)
r, s = call(64, "%s", ffi.cast("const char *", msg))
print("castptr", n(r), s)
r, s = call(64, "%s", "literal")
print("literal", n(r), s)
r, s = call(64, "%s", msg + 2)
print("interior", n(r), s)

-- Repeated calls reuse the buffer.
r, s = call(64, "%d-%s", ffi.cast("int", 5), "x")
print("repeat1", n(r), s)
r, s = call(64, "%d-%s", ffi.cast("int", 6), "y")
print("repeat2", n(r), s)

-- Truncation still returns the full length.
r, s = call(4, "%s", "abcdefgh")
print("trunc", n(r), s)
r, s = call(1, "%s", "abcdefgh")
print("trunc1", n(r), s)
r, s = call(7, "%d", ffi.cast("int", 12345678))
print("trunc-int", n(r), s)
r = call(0, "%s", "abcdefgh")
print("zero", n(r), ffi.string(buf, 4))

-- Mixed shapes in one call.
r, s = call(64, "%s=%d (%s) %.2f", "k", ffi.cast("int", 3), "v",
            ffi.cast("double", 1.5))
print("mixed", n(r), s)
