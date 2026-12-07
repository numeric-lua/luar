-- jit/252_table_float_k.lua -- float table element combined with a float K.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/252_table_float_k: skipped (no native target)")
  return
end

local N = 1000
local t = {}
for i = 1, N do t[i] = i + 0.5 end

local function fadd (n)
  local s = 0.0
  for i = 1, n do s = s + (t[i] + 2.5) end
  return s
end
local function fsub (n)
  local s = 0.0
  for i = 1, n do s = s + (t[i] - 2.5) end
  return s
end
local function fmul (n)
  local s = 0.0
  for i = 1, n do s = s + (t[i] * 2.5) end
  return s
end

jit.flush()
jit.off()
local wa, ws, wm = fadd(N), fsub(N), fmul(N)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
H.eq(fadd(N), wa, "table + 2.5")
H.check(jit.stats().ir_executed > before, "TGETF + 2.5 trace did not execute")
before = jit.stats().ir_executed
H.eq(fsub(N), ws, "table - 2.5")
H.check(jit.stats().ir_executed > before, "TGETF - 2.5 trace did not execute")
before = jit.stats().ir_executed
H.eq(fmul(N), wm, "table * 2.5")
H.check(jit.stats().ir_executed > before, "TGETF * 2.5 trace did not execute")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/252_table_float_k ok")
