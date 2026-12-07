-- ffi/370_funcptr_bulk.lua -- function pointer arrays across bulk APIs.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/370_funcptr_bulk: skipped (no native target)")
  return
end

ffi.cdef[[
int abs(int);
typedef int (*F370_Fn)(int);
]]

local f = ffi.cast("F370_Fn", ffi.C.abs)
local a = ffi.new("F370_Fn[3]")
a[0], a[1] = f, f

do
  local n, sum = 0, 0
  for i, v in ffi.array_iter(a) do
    n = n + 1
    if v ~= nil then sum = sum + v(-i) end
  end
  H.eq(n, 3, "funcptr iter count")
  H.eq(sum, 3, "funcptr iter calls")
end

do
  local sum = 0
  for v in ffi.array_values(a, 2) do sum = sum + v(-4) end
  H.eq(sum, 8, "funcptr values calls")
end

do
  local t = ffi.array_totable(a)
  H.eq(t[1](-5), 5, "funcptr table first")
  H.eq(t[2](-6), 6, "funcptr table second")
  H.eq(t[3], nil, "funcptr table null")
end

do
  local big = ffi.new("F370_Fn[100]")
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  local sum = 0
  for i in ffi.array_iter(big, 100, 0) do sum = sum + i end
  H.eq(sum, 5050, "funcptr index-only sum")
  local st = jit.stats()
  H.check(st.ir_compiled >= 1, "funcptr index trace compiled")
  H.check(st.ir_executed >= 1, "funcptr index trace executed")
end

do
  local dst = ffi.new("F370_Fn[3]")
  ffi.array_fill(dst, a, 3)
  H.eq(dst[0](-7), 7, "funcptr fill first")
  H.eq(dst[1](-8), 8, "funcptr fill second")
  H.eq(dst[2], nil, "funcptr fill null")
end

print("ffi/370_funcptr_bulk ok")
