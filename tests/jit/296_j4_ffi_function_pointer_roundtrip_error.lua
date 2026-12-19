-- jit/296_j4_ffi_function_pointer_roundtrip_error.lua -- round-trip errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/296_j4_ffi_function_pointer_roundtrip_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/296_j4_ffi_function_pointer_roundtrip_error: skipped (FFI unavailable)")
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
  f:set(function () error("e296") end)
  local c = 0
  for _ = 1, 5 do if f(1) == nil then c = c + 1 end end
  H.eq(c, 5, "erroring round-trip loop returns NULL")
end

do H.check(ffi.callback_error():find("e296", 1, true) ~= nil, "error report") end

do
  f:set(function () return lib.helper_id_fn(a) end)
  H.eq(run(5), 15, "restored round-trip loop")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/296_j4_ffi_function_pointer_roundtrip_error ok")
