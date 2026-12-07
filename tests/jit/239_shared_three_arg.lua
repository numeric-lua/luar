-- jit/239_shared_three_arg.lua -- shared integer k folded in the four
-- x*k +/- y*k +/- z forms.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/239_shared_three_arg: skipped (no native target)")
  return
end

local k = 3
local function f1 (x, y, z) return x * k + y * k + z end
local function f2 (x, y, z) return x * k + y * k - z end
local function f3 (x, y, z) return x * k - y * k + z end
local function f4 (x, y, z) return x * k - y * k - z end
local function loop1 (n) local s = 0 for i = 1, n do s = s + f1(i, 2, 3) end return s end
local function loop2 (n) local s = 0 for i = 1, n do s = s + f2(i, 2, 3) end return s end
local function loop3 (n) local s = 0 for i = 1, n do s = s + f3(i, 2, 3) end return s end
local function loop4 (n) local s = 0 for i = 1, n do s = s + f4(i, 2, 3) end return s end
local loops = {loop1, loop2, loop3, loop4}

jit.flush()
jit.off()
local want = {}
for i = 1, 4 do want[i] = loops[i](1000) end
local want_max = (function ()
  local s = 0
  for _ = 1, 1000 do s = s + f1(math.maxinteger, math.maxinteger, 7) end
  return s
end)()
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
for i = 1, 4 do
  local before = jit.stats().ir_executed
  H.eq(loops[i](1000), want[i], "shared form " .. i)
  H.check(jit.stats().ir_executed > before,
          "shared form " .. i .. " did not execute natively")
end
local gmax = 0
for _ = 1, 1000 do gmax = gmax + f1(math.maxinteger, math.maxinteger, 7) end
H.eq(gmax, want_max, "shared overflow")

k = 5
H.eq(loop1(1000), 5 * (1000 * 1001 // 2 + 2 * 1000) + 3 * 1000,
     "shared mutation add")
H.eq(loop4(1000), 5 * (1000 * 1001 // 2 - 2 * 1000) - 3 * 1000,
     "shared mutation sub")
k = 1.5
H.eq(loop1(1000), 1.5 * (1000 * 1001 / 2 + 2 * 1000) + 3 * 1000,
     "shared tag change add")
H.eq(loop4(1000), 1.5 * (1000 * 1001 / 2 - 2 * 1000) - 3 * 1000,
     "shared tag change sub + fallback")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop1(300) + loop4(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (3 * (300 * 301 // 2 + 2 * 300) + 3 * 300 +
                3 * (300 * 301 // 2 - 2 * 300) - 3 * 300),
     "shared GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/239_shared_three_arg ok")
