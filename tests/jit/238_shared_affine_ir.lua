-- jit/238_shared_affine_ir.lua -- integer shared upvalue x*k +/- y*k,
-- folded to (x +/- y)*k with one ULOAD.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/238_shared_affine_ir: skipped (no native target)")
  return
end

local k = 3
local function fadd (x, y) return x * k + y * k end
local function fsub (x, y) return x * k - y * k end
local function loop_add (n)
  local s = 0
  for i = 1, n do s = s + fadd(i, 2) end
  return s
end
local function loop_sub (n)
  local s = 0
  for i = 1, n do s = s + fsub(i, 2) end
  return s
end

jit.flush()
jit.off()
local wa, ws = loop_add(1000), loop_sub(1000)
local wmax = (function ()
  local s = 0
  for _ = 1, 1000 do s = s + fadd(math.maxinteger, math.maxinteger) end
  return s
end)()
local wmin = (function ()
  local s = 0
  for _ = 1, 1000 do s = s + fsub(math.mininteger, math.mininteger) end
  return s
end)()
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(loop_add(1000), wa, "shared add")
H.check(jit.stats().ir_executed > before, "shared add trace did not execute")
before = jit.stats().ir_executed
H.eq(loop_sub(1000), ws, "shared sub")
H.check(jit.stats().ir_executed > before, "shared sub trace did not execute")
local gmax = 0
for _ = 1, 1000 do gmax = gmax + fadd(math.maxinteger, math.maxinteger) end
H.eq(gmax, wmax, "shared add overflow")
local gmin = 0
for _ = 1, 1000 do gmin = gmin + fsub(math.mininteger, math.mininteger) end
H.eq(gmin, wmin, "shared sub overflow")

k = 5
H.eq(loop_add(1000), 5 * (1000 * 1001 // 2 + 2 * 1000), "shared mutation")
k = 1.5
H.eq(loop_add(1000), 1.5 * (1000 * 1001 / 2 + 2 * 1000),
     "shared tag change")
k = 3
collectgarbage("incremental")
local acc = 0
for _ = 1, 20 do
  acc = acc + loop_add(300)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * 3 * (300 * 301 // 2 + 2 * 300), "shared GC")
collectgarbage("generational")
collectgarbage("collect")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/238_shared_affine_ir ok")
