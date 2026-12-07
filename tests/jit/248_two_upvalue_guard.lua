-- jit/248_two_upvalue_guard.lua -- x*k+y*c+z must guard all argument slots.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/248_two_upvalue_guard: skipped (no native target)")
  return
end

local k, c = 3, 5
local y, z = 2, 3
local function f (x, y, z) return x * k + y * c + z end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, y, z) end
  return s
end

jit.flush()
jit.off()
local wi = loop(1000)
y, z = 2.5, 3.5
local wf = loop(1000)
y, z = 2, 3
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop(1000), wi, "int args")
y, z = 2.5, 3.5
H.eq(loop(1000), wf, "float args")
H.check(math.type(loop(10)) == "float", "mixed result type")
y, z = 2, 3
H.eq(loop(1000), wi, "int restored")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/248_two_upvalue_guard ok")
