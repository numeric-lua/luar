-- jit/232_three_arg_upval.lua -- three-arg leaves with one captured numeric
-- upvalue: x*k+y+z, x+y*k+z, x+y+z*k.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/232_three_arg_upval: skipped (no native target)")
  return
end

local k = 3
local function f1 (x, y, z) return x * k + y + z end
local function f2 (x, y, z) return x + y * k + z end
local function f3 (x, y, z) return x + y + z * k end
local function loop (f, n)
  local s = 0
  for i = 1, n do s = s + f(i, 2, 3) end
  return s
end

jit.flush()
jit.off()
local w1, w2, w3 = loop(f1, 1000), loop(f2, 1000), loop(f3, 1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop(f1, 1000), w1, "x*k+y+z")
H.eq(loop(f2, 1000), w2, "x+y*k+z")
H.eq(loop(f3, 1000), w3, "x+y+z*k")
H.check(jit.stats().ir_executed >= before + 3,
        "three-arg upvalue traces did not execute")

k = 5
H.eq(loop(f1, 1000), 5 * 1000 * 1001 // 2 + 2 * 1000 + 3 * 1000,
     "three-arg upvalue mutation")
k = 1.5
H.eq(loop(f1, 1000), 1.5 * 1000 * 1001 / 2 + 2 * 1000 + 3 * 1000,
     "three-arg upvalue tag change")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop(f1, 300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * 300 * 301 // 2 + 2 * 300 + 3 * 300),
     "three-arg upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/232_three_arg_upval ok")
