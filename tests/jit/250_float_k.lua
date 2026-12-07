-- jit/250_float_k.lua -- int/float operands with float K constants.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/250_float_k: skipped (no native target)")
  return
end

local function sum_add (n)
  local s = 0.0
  for i = 1, n do s = s + (i + 0.5) end
  return s
end
local function sum_sub (n)
  local s = 0.0
  for i = 1, n do s = s + (i - 0.5) end
  return s
end
local function sum_mul (n)
  local s = 0.0
  for i = 1, n do s = s + (i * 0.5) end
  return s
end
local function sum_float_src (n)
  local a = 1.5
  local s = 0.0
  for _ = 1, n do s = s + (a + 0.5) end
  return s
end

jit.flush()
jit.off()
local wa, ws, wm, wf = sum_add(1000), sum_sub(1000), sum_mul(1000),
                       sum_float_src(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(sum_add(1000), wa, "i + 0.5")
H.check(jit.stats().ir_executed > before, "i+0.5 trace did not execute")
before = jit.stats().ir_executed
H.eq(sum_sub(1000), ws, "i - 0.5")
H.check(jit.stats().ir_executed > before, "i-0.5 trace did not execute")
before = jit.stats().ir_executed
H.eq(sum_mul(1000), wm, "i * 0.5")
H.check(jit.stats().ir_executed > before, "i*0.5 trace did not execute")
before = jit.stats().ir_executed
H.eq(sum_float_src(1000), wf, "float source + 0.5")
H.check(jit.stats().ir_executed > before, "float-source trace did not execute")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/250_float_k ok")
