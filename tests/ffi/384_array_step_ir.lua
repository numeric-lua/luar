-- ffi/384_array_step_ir.lua -- strided iterators on the J4 bulk path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/384_array_step_ir: skipped (no native target)")
  return
end

local N = 200000
local a = ffi.new("int[?]", N)
for i = 0, N - 1 do a[i] = i % 7 end

local function sum_values (step)
  local s = 0
  for v in ffi.array_values(a, N // step, 0, step) do s = s + v end
  return s
end

local function sum_iter (step)
  local s, idx = 0, 0
  for i, v in ffi.array_iter(a, N // step, 0, step) do
    idx = idx + 1
    if i ~= idx then return -1 end
    s = s + v
  end
  return s
end

local function sum_numbers (step)
  local s = 0
  for v in ffi.array_numbers(a, N // step, 0, step) do s = s + v end
  return s
end

jit.flush()
jit.off()
local ref2 = sum_values(2)
local ref3 = sum_iter(3)
local ref4 = sum_numbers(4)
H.eq(ref2, sum_values(2), "values reference")
H.eq(ref3, sum_iter(3), "iter reference")
H.eq(ref4, sum_numbers(4), "numbers reference")

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_values(2), ref2, "values step2 traced")
H.eq(sum_iter(3), ref3, "iter step3 traced")
H.eq(sum_numbers(4), ref4, "numbers step4 traced")

local p = ffi.cast("int *", a)
local ps = 0
for _, v in ffi.array_iter(p, N // 2, 1, 2) do ps = ps + v end
H.check(ps >= 0, "pointer step2 traced")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no strided trace compiled")
H.check(st.ir_executed >= 1, "no strided trace executed")

print("ffi/384_array_step_ir ok")
