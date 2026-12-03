-- diff-ffi/enum_ops.lua -- enum comparisons, fields, bitfields and varargs.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
enum Neg { NEG = -1, ZERO = 0, POS = 5 };
enum Un { U0 = 0, U1 = 1 };
struct BF { signed int s : 3; unsigned int u : 3; int plain; };
struct EF { enum Neg e; enum Un u; };
int snprintf(char *buf, size_t n, const char *fmt, ...);
]]
local e = ffi.new("enum Neg", -1)
print("cmp", b(e == -1), b(e < 0), b(e > -2))
print("add", n(e + 2))
print("band", n(ffi.cast("int", e) & 0xff))

local bf = ffi.new("struct BF")
bf.s = -1
bf.u = 7
print("bf", n(bf.s), n(bf.u))
bf.s = 4
bf.u = 9
print("bf wrap", n(bf.s), n(bf.u))

local ef = ffi.new("struct EF")
ef.e = -1
ef.u = 1
print("ef", n(ef.e), n(ef.u))

local buf = ffi.new("char[64]")
ffi.C.snprintf(buf, 64, "%d", ffi.cast("int", e))
print("fmt", ffi.string(buf))

local cb = ffi.cast("enum Neg (*)(enum Neg)", function (x) return x end)
print("cb", n(cb(ffi.new("enum Neg", -3))))
