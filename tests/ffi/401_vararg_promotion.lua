-- tests/ffi/401_vararg_promotion.lua -- Lua numbers promote to double in
-- variadic calls, matching LuaJIT; integer slots need an explicit cast.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/401_vararg_promotion: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
ffi.cdef[[
int snprintf (char *str, size_t size, const char *format, ...);
]]
local buffer = ffi.new("char[128]")
local function format (...)
  ffi.C.snprintf(buffer, 128, ...)
  return ffi.string(buffer)
end

H.eq(format("%.1f", 1), "1.0", "an integer value reaches %f as a double")
H.eq(format("%.0f", 2147483648), "2147483648")
H.eq(format("%d", ffi.cast("int", 42)), "42")
H.eq(format("%lld", ffi.cast("long long", 5000000000)), "5000000000")
H.eq(format("%s %s", "a", "b"), "a b")

print("ffi/401_vararg_promotion ok")
