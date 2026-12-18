-- jit/273_j4_ffi_null_function_loop.lua -- NULL function pointer calls in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/273_j4_ffi_null_function_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/273_j4_ffi_null_function_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f = ffi.callback("int (* (int))(int)", function () return nil end)
local p = f(1)

do
  local fails = 0
  for _ = 1, 5 do
    local ok = pcall(function () return p(1) end)
    if not ok then fails = fails + 1 end
  end
  H.eq(fails, 5, "five NULL calls rejected")
end

do
  local ok, err = pcall(function () return p(1) end)
  H.eq(ok, false, "NULL call fails")
  H.check(tostring(err):find("NULL function pointer", 1, true) ~= nil,
          "NULL error message")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local q = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(q(-8), 8, "valid function pointer")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/273_j4_ffi_null_function_loop ok")
