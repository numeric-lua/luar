-- jit/249_float_two_arg.lua -- two-argument float leaves x+y/x-y/x*y.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/249_float_two_arg: skipped (no native target)")
  return
end

local a, b = 1.5, 2.5
local function fadd (x, y) return x + y end
local function fsub (x, y) return x - y end
local function fmul (x, y) return x * y end
local function loop_add (n)
  local s = 0.0
  for _ = 1, n do s = s + fadd(a, b) end
  return s
end
local function loop_sub (n)
  local s = 0.0
  for _ = 1, n do s = s + fsub(a, b) end
  return s
end
local function loop_mul (n)
  local s = 0.0
  for _ = 1, n do s = s + fmul(a, b) end
  return s
end

jit.flush()
jit.off()
local wa, ws, wm = loop_add(1000), loop_sub(1000), loop_mul(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop_add(1000), wa, "float add")
H.check(jit.stats().ir_executed > before, "float add trace did not execute")
before = jit.stats().ir_executed
H.eq(loop_sub(1000), ws, "float sub")
H.check(jit.stats().ir_executed > before, "float sub trace did not execute")
before = jit.stats().ir_executed
H.eq(loop_mul(1000), wm, "float mul")
H.check(jit.stats().ir_executed > before, "float mul trace did not execute")

a, b = 10.5, -0.25
H.eq(loop_add(1000), 1000 * (10.5 - 0.25), "float add mutation")
a, b = 0.5, 3.5
H.eq(loop_sub(1000), 1000 * (0.5 - 3.5), "float sub mutation")
a, b = 1.5, 2.5
H.eq(loop_mul(1000), 1000 * (1.5 * 2.5), "float mul restored")
a, b = 2, 2.5
H.eq(loop_add(1000), 1000 * (2 + 2.5), "int/float fallback")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/249_float_two_arg ok")
