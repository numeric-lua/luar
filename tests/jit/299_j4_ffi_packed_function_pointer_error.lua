-- jit/299_j4_ffi_packed_function_pointer_error.lua -- packed fnptr error loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/299_j4_ffi_packed_function_pointer_error: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/299_j4_ffi_packed_function_pointer_error: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J299P { char c; int i; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q = ffi.new("struct J299P", {1, 2})
local f = ffi.callback("int (* (struct J299P))(int)", function () return a end)

local function run (n)
  local s = 0
  for i = 1, n do s = s + f(q)(-i) end
  return s
end

do H.eq(run(10), 55, "packed fn pointer loop") end

do
  f:set(function () error("e299") end)
  local c = 0
  for _ = 1, 5 do if f(q) == nil then c = c + 1 end end
  H.eq(c, 5, "packed error loop returns NULL")
end

do H.check(ffi.callback_error():find("e299", 1, true) ~= nil, "error report") end

do
  f:set(function () return a end)
  H.eq(run(5), 15, "restored packed fn pointer loop")
end

do
  f:free()
  H.raises(function () return f(q) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/299_j4_ffi_packed_function_pointer_error ok")
