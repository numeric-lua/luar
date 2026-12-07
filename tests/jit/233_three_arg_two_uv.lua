-- jit/233_three_arg_two_uv.lua -- x*k + y*c + z with three arguments.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/233_three_arg_two_uv: skipped (no native target)")
  return
end

local k, c = 3, 5
local function f (x, y, z) return x * k + y * c + z end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, 2, 3) end
  return s
end

jit.flush()
jit.off()
local want = loop(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop(1000), want, "three-arg two-upvalue")
H.check(jit.stats().ir_executed > before,
        "three-arg two-upvalue trace did not execute")

k = 7
H.eq(loop(1000), 7 * 1000 * 1001 // 2 + 5 * 2 * 1000 + 3 * 1000,
     "three-arg two-upvalue k mutation")
c = 0.5
H.eq(loop(1000), 7 * 1000 * 1001 // 2 + 0.5 * 2 * 1000 + 3 * 1000,
     "three-arg two-upvalue c tag change")
k, c = 3, 5
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * 300 * 301 // 2 + 5 * 2 * 300 + 3 * 300),
     "three-arg two-upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/233_three_arg_two_uv ok")
