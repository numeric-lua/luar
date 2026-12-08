-- jit/105_stats_reset.lua -- jit.stats counters and flush reset.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/105_stats_reset: skipped (no native target)")
  return
end

jit.flush()
H.eq(type(jit.stats()), "table", "stats table")

local function sum (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end

do
  local s = jit.stats()
  H.eq(s.ir_compiled, 0, "initial compiled")
  H.eq(s.ir_executed, 0, "initial executed")
end

jit.opt.start("hotloop=1", "ir=1")
jit.on()

do
  H.eq(sum(100), 5050, "sum")
  local s = jit.stats()
  H.check(s.ir_compiled >= 1, "compiled after loop")
  H.check(s.ir_executed >= 1, "executed after loop")
end

do
  H.eq(sum(200), 20100, "second sum")
  local s = jit.stats()
  H.check(s.ir_executed >= 2, "executions accumulate")
end

do
  jit.flush()
  local s = jit.stats()
  H.eq(s.ir_compiled, 0, "flush compiled reset")
  H.eq(s.ir_executed, 0, "flush executed reset")
end

do
  H.eq(sum(500), 125250, "sum after flush")
  H.check(jit.stats().ir_compiled >= 1, "recompiled after flush")
end

print("jit/105_stats_reset ok")
