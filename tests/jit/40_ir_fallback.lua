-- jit/40_ir_fallback.lua -- unsupported IR traces must fall back safely.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/40_ir_fallback: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("ir=1")
jit.on()

-- J4 roots only for/generic-for backedges; a while loop with float
-- arithmetic stays on the interpreter/J2 path.
local i, s = 0, 0.0
while i < 1000 do s = s + i * 0.5; i = i + 1 end
H.eq(s, 249750.0)
H.eq(jit.stats().ir_executed, 0)

-- a fresh integer loop in the same mode still compiles and executes
local function ints (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end
H.eq(ints(1000), 500500)
H.check(jit.stats().ir_executed >= 1, "integer IR trace did not execute")

jit.flush()
jit.opt.start("ir=0")
jit.on()
print("jit/40_ir_fallback ok")
