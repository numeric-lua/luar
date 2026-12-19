-- jit/292_j4_ffi_function_pointer_error_loop.lua -- fn ptr callback error loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/292_j4_ffi_function_pointer_error_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/292_j4_ffi_function_pointer_error_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef "int abs (int);"

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local f = ffi.callback("int (* (int))(int)", function () return a end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(1)(-i) end
  return s
end

do H.eq(run(10), 55, "live fn pointer loop") end

do
  f:set(function () error("e292") end)
  local c = 0
  for _ = 1, 5 do if f(1) == nil then c = c + 1 end end
  H.eq(c, 5, "erroring fn pointer loop returns NULL")
end

do H.check(ffi.callback_error():find("e292", 1, true) ~= nil, "error report") end

do
  f:set(function () return a end)
  H.eq(run(5), 15, "recovered fn pointer loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/292_j4_ffi_function_pointer_error_loop ok")
