-- jit/295_j4_ffi_function_pointer_roundtrip_loop.lua -- round-trip in loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/295_j4_ffi_function_pointer_roundtrip_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/295_j4_ffi_function_pointer_roundtrip_loop: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
int (*helper_id_fn (int (*)(int))) (int);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.cast("int (*)(int)", 0)
local a = ffi.cast("int (*)(int)", ffi.C.abs)
local f = ffi.callback("int (* (int))(int)",
                       function () return lib.helper_id_fn(a) end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(1)(-i) end
  return s
end

do H.eq(run(10), 55, "round-trip loop") end

do
  f:set(function () return lib.helper_id_fn(p) end)
  local c = 0
  for _ = 1, 5 do if f(1) == nil then c = c + 1 end end
  H.eq(c, 5, "round-trip NULL loop")
end

do
  f:set(function () return lib.helper_id_fn(a) end)
  H.eq(run(5), 15, "restored round-trip loop")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/295_j4_ffi_function_pointer_roundtrip_loop ok")
