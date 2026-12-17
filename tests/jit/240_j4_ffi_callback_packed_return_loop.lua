-- jit/240_j4_ffi_callback_packed_return_loop.lua -- packed callback return in
-- a hot loop.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/240_j4_ffi_callback_packed_return_loop: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/240_j4_ffi_callback_packed_return_loop: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J240P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J240P", {1, 2})
local f = ffi.callback("struct J240P (struct J240P)", function (v)
  return ffi.new("struct J240P", {v.c + 1, v.i + 2})
end)

local function run (n)
  local s = 0
  for _ = 1, n do
    local r = f(p)
    s = s + r.c + r.i
  end
  return s
end

do H.eq(run(100), 600, "packed return loop") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function () error("e240") end)
  H.eq(run(10), 0, "erroring packed return loop")
  H.check(ffi.callback_error():find("e240", 1, true) ~= nil, "error report")
end

do
  f:set(function (v) return ffi.new("struct J240P", {v.c, v.i}) end)
  H.eq(run(10), 30, "recovered packed return loop")
end

do
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local g = ffi.callback("struct J240P (struct J240P)", function (v) return v end)
  H.eq(g(p).i, 2, "new packed return callback")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/240_j4_ffi_callback_packed_return_loop ok")
