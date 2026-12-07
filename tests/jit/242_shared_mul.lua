-- jit/242_shared_mul.lua -- integer shared k in x*k*(y*k), folded to k^2*x*y.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/242_shared_mul: skipped (no native target)")
  return
end

local k = 3
local function f (x, y) return x * k * (y * k) end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, 2) end
  return s
end

jit.flush()
jit.off()
local want = loop(1000)
local want_max = (function ()
  local s = 0
  for _ = 1, 1000 do s = s + f(math.maxinteger, math.maxinteger) end
  return s
end)()
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop(1000), want, "shared product")
H.check(jit.stats().ir_executed > before,
        "shared product trace did not execute")
local gmax = 0
for _ = 1, 1000 do gmax = gmax + f(math.maxinteger, math.maxinteger) end
H.eq(gmax, want_max, "shared product overflow")

k = 5
H.eq(loop(1000), 5 * 5 * 2 * (1000 * 1001 // 2), "shared product mutation")
k = 1.5
H.eq(loop(1000), 1.5 * 1.5 * 2 * (1000 * 1001 / 2),
     "shared product tag change")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * 3 * 2 * (300 * 301 // 2)), "shared product GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/242_shared_mul ok")
