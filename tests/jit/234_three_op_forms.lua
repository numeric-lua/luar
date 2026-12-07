-- jit/234_three_op_forms.lua -- x+y*z*k, x-y*z*k and x*y*z*k in J4.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/234_three_op_forms: skipped (no native target)")
  return
end

local k = 3
local function f_add (x, y, z) return x + y * z * k end
local function f_sub (x, y, z) return x - y * z * k end
local function f_mul (x, y, z) return x * y * z * k end
local function loop_add (n)
  local s = 0
  for i = 1, n do s = s + f_add(i, 2, 3) end
  return s
end
local function loop_sub (n)
  local s = 0
  for i = 1, n do s = s + f_sub(i, 2, 3) end
  return s
end
local function loop_mul (n)
  local s = 0
  for i = 1, n do s = s + f_mul(i, 2, 3) end
  return s
end

jit.flush()
jit.off()
local wa, ws, wm = loop_add(1000), loop_sub(1000), loop_mul(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop_add(1000), wa, "x+y*z*k")
H.check(jit.stats().ir_executed > before, "x+y*z*k trace did not execute")
before = jit.stats().ir_executed
H.eq(loop_sub(1000), ws, "x-y*z*k")
H.check(jit.stats().ir_executed > before, "x-y*z*k trace did not execute")
before = jit.stats().ir_executed
H.eq(loop_mul(1000), wm, "x*y*z*k")
H.check(jit.stats().ir_executed > before, "x*y*z*k trace did not execute")

k = 5
H.eq(loop_add(1000), 5 * 2 * 3 * 1000 + 1000 * 1001 // 2,
     "x+y*z*k mutation")
k = 1.5
H.eq(loop_sub(1000), 1000 * 1001 // 2 - 1.5 * 2 * 3 * 1000,
     "x-y*z*k tag change")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop_mul(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * 2 * 3 * 300 * 301 // 2), "x*y*z*k GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/234_three_op_forms ok")
