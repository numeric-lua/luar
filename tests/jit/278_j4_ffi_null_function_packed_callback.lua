-- jit/278_j4_ffi_null_function_packed_callback.lua -- NULL call in packed cb.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/278_j4_ffi_null_function_packed_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/278_j4_ffi_null_function_packed_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J278P { char c; int i; } __attribute__((packed));
int (*helper_null_fn (void)) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = lib.helper_null_fn()
local q = ffi.new("struct J278P", {1, 2})
local f = ffi.callback("int (struct J278P)", function ()
  return p(1)
end)

do H.eq(f(q), 0, "NULL call in packed callback becomes zero") end

do
  H.check(ffi.callback_error():find("NULL function pointer", 1, true) ~= nil,
          "NULL error reported")
end

do H.eq(ffi.callback_error(), nil, "error consumed") end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

do
  local a = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(a(-4), 4, "valid function pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/278_j4_ffi_null_function_packed_callback ok")
