-- jit/245_chain_product2.lua -- x*k*y*k with one shared integer upvalue.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/245_chain_product2: skipped (no native target)")
  return
end

local k = 3
local function f (x, y) return x * k * y * k end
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
  for _ = 1, 1000 do s = s + f(math.maxinteger, 2) end
  return s
end)()
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop(1000), want, "chain2")
H.check(jit.stats().ir_executed > before, "chain2 trace did not execute")
local gmax = 0
for _ = 1, 1000 do gmax = gmax + f(math.maxinteger, 2) end
H.eq(gmax, want_max, "chain2 overflow")

k = 5
H.eq(loop(1000), 5 * 5 * 2 * (1000 * 1001 // 2), "chain2 mutation")
k = 1.5
H.eq(loop(1000), 1.5 * 1.5 * 2 * (1000 * 1001 / 2),
     "chain2 tag change")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * 3 * 2 * (300 * 301 // 2)), "chain2 GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/245_chain_product2 ok")
