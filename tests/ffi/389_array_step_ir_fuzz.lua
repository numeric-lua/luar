-- ffi/389_array_step_ir_fuzz.lua -- compare strided JIT loops with the
-- interpreter across randomized offsets, counts and signed steps.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x389)

local function ref_values (a, cnt, off, step)
  local s = 0
  for v in ffi.array_values(a, cnt, off, step) do s = s + v end
  return s
end

local function ref_iter (a, cnt, off, step)
  local s, k = 0, 0
  for i, v in ffi.array_iter(a, cnt, off, step) do
    k = k + 1
    if i ~= k then return -1 end
    s = s + v
  end
  return s
end

local function ref_numbers (a, cnt, off, step)
  local s = 0
  for v in ffi.array_numbers(a, cnt, off, step) do s = s + v end
  return s
end

jit.flush()
jit.off()

for _ = 1, 120 do
  local n = math.random(10, 60)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = math.random(-9, 9) end
  local step = math.random(-4, 4)
  if step == 0 then step = 1 end
  local off
  if step > 0 then off = math.random(0, n - 1)
  else off = math.random(0, n - 1) end
  local cnt
  if step > 0 then cnt = (n - 1 - off) // step + 1
  else cnt = off // (-step) + 1 end

  local rv = ref_values(a, cnt, off, step)
  local ri = ref_iter(a, cnt, off, step)
  local rn = ref_numbers(a, cnt, off, step)
  H.eq(ri, rv, "reference iter/values")
  H.eq(rn, rv, "reference numbers/values")

  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(ref_values(a, cnt, off, step), rv, "jit values")
  H.eq(ref_iter(a, cnt, off, step), ri, "jit iter")
  H.eq(ref_numbers(a, cnt, off, step), rn, "jit numbers")

  local p = ffi.cast("int *", a)
  local ps = 0
  for _, v in ffi.array_iter(p, cnt, off, step) do ps = ps + v end
  H.eq(ps, rv, "jit pointer")
  jit.off()
end

print("ffi/389_array_step_ir_fuzz ok")
