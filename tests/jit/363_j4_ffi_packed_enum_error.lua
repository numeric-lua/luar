-- jit/363_j4_ffi_packed_enum_error.lua -- erroring packed enum callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/363_j4_ffi_packed_enum_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/363_j4_ffi_packed_enum_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
enum J363E { J363_A = 1, J363_B = 2 };
struct J363P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q = ffi.new("struct J363P", {1, 2})
local f = ffi.callback("enum J363E (int, struct J363P)",
                       function () return ffi.cast("enum J363E", 99) end)

do H.eq(f(1, q), 99, "initial packed enum") end

do
  f:set(function () error("e363") end)
  H.eq(f(1, q), 0, "erroring packed enum returns 0")
  H.check(ffi.callback_error():find("e363", 1, true) ~= nil, "error report")
end

do
  f:set(function () return ffi.cast("enum J363E", 9) end)
  H.eq(f(1, q), 9, "recovered packed enum")
end

do
  f:free()
  H.raises(function () return f(1, q) end, "already freed")
end

do
  local g = ffi.callback("enum J363E (int, struct J363P)",
                         function () return ffi.cast("enum J363E", 2) end)
  H.eq(g(1, q), 2, "new packed enum callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/363_j4_ffi_packed_enum_error ok")
