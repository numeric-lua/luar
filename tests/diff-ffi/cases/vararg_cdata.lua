-- diff-ffi/vararg_cdata.lua -- cdata scalars in the variadic part.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
ffi.cdef[[
int snprintf(char *buf, size_t n, const char *fmt, ...);
enum Neg { NEG = -1, POS = 5 };
enum Un { U0 = 0, U1 = 1 };
]]
local buf = ffi.new("char[?]", 128)
local function fmt (...)
  ffi.C.snprintf(buf, 128, ...)
  return ffi.string(buf)
end
print("enum neg", fmt("%d", ffi.new("enum Neg", -1)))
print("enum un", fmt("%d", ffi.new("enum Un", 1)))
print("int32", fmt("%d", ffi.new("int32_t", -7)))
print("bool", fmt("%d", ffi.new("bool", true)), fmt("%d", ffi.new("bool", false)))
print("float", fmt("%.2f", ffi.new("float", 1.5)))
print("int64", fmt("%lld", ffi.new("int64_t", -5)))
print("uint64", fmt("%llu", ffi.new("uint64_t", 5000000000)))
