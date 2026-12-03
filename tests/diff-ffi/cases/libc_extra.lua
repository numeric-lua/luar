-- diff-ffi/libc_extra.lua -- variadic calls and pointer-out parameters.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
int snprintf (char *str, size_t size, const char *format, ...);
long strtol (const char *nptr, char **endptr, int base);
int strcmp (const char *left, const char *right);
int memcmp (const void *left, const void *right, size_t size);
]]
local buffer = ffi.new("char[64]")
local written = ffi.C.snprintf(buffer, 64, "%d %s %.2f %c",
  ffi.cast("int", 42), "hi", 3.5, ffi.cast("int", 65))
print(n(written))
print(ffi.string(buffer))

local endptr = ffi.new("char *[1]")
local value = ffi.C.strtol("123xyz", endptr, 10)
print(n(value))
print(ffi.string(endptr[0]))

local comparison = ffi.C.strcmp("abc", "abd")
print(comparison < 0 and "lt" or "ge")
local same = ffi.C.memcmp("abc", "abc", 3)
print(n(same))

ffi.C.snprintf(buffer, 64, "%.1f", 1)
print(ffi.string(buffer))

local small = ffi.new("char[4]")
local needed = ffi.C.snprintf(small, 4, "%s", "abcdef")
print(n(needed))
print(ffi.string(small))
