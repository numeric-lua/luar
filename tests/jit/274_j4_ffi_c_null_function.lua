-- jit/274_j4_ffi_c_null_function.lua -- C function returning a NULL fn pointer.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/274_j4_ffi_c_null_function: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/274_j4_ffi_c_null_function: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int (*helper_null_fn (void)) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = lib.helper_null_fn()
do H.check(tostring(p):find("NULL", 1, true) ~= nil, "C returns NULL fnptr") end

do
  H.raises(function () return p(1) end, "NULL function pointer")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local fails = 0
  for _ = 1, 3 do
    if not pcall(function () return p(1) end) then fails = fails + 1 end
  end
  H.eq(fails, 3, "repeated NULL calls rejected")
end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-8), 8, "valid function pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/274_j4_ffi_c_null_function ok")
