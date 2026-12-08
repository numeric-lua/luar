-- jit/114_ir_zero.lua -- ir=0 suppresses IR compilation but keeps loops.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/114_ir_zero: skipped (no native target)")
  return
end

local function sum (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end

jit.flush()
jit.opt.start("hotloop=1", "ir=0")
jit.on()

do
  H.eq(sum(100), 5050, "loop with ir off")
end

do
  H.eq(jit.stats().ir_compiled, 0, "no IR compiled")
end

do
  H.eq(sum(200), 20100, "second loop with ir off")
end

do
  jit.opt.start("ir=1")
  jit.flush()
  H.eq(sum(1000), 500500, "loop with ir on")
end

do
  H.check(jit.stats().ir_compiled >= 1, "IR compiled after enabling")
end

print("jit/114_ir_zero ok")
