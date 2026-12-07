-- jit/227_j4_float_for_native.lua -- J4 native float-controlled for loops.
--
-- The IR emitter used to support only the integer count/step FORLOOP form,
-- so every float-controlled loop fell back to J2/the interpreter.  The
-- recorder now accepts a uniform float control triplet and the emitter
-- re-derives Lua's exact floatforloop() condition (step > 0 ? idx <= limit
-- : limit <= idx) in SSE, including the unordered/NaN cases.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/227_j4_float_for_native: skipped (no native target)")
  return
end

local function interp (f, ...)
  jit.off()
  local r = f(...)
  jit.on()
  return r
end

local function check (name, f, ...)
  local want = interp(f, ...)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  local got = f(...)
  H.eq(got, want, name)
end

check("sum", function (n)
  local s = 0.0
  for i = 1.0, n do s = s + i end
  return s
end, 1000)

check("fractional step", function (n)
  local s = 0.0
  for i = 0.5, n, 0.5 do s = s + i end
  return s
end, 100)

check("descending fractional step", function (n)
  local s = 0.0
  for i = n, 1.0, -0.25 do s = s + i end
  return s
end, 100)

-- A float-controlled loop with an integer body never reads the control
-- variable; this is the shape that used to hang the integer emitter.
check("integer body", function (n)
  local s = 0
  for i = 1.0, n do s = s + 1 end
  return s
end, 2000)

-- The step does not land exactly on the limit; the trip count must match
-- the interpreter's accumulated-double behaviour.
check("inexact step", function (n)
  local s = 0.0
  for i = 1.0, n, 0.1 do s = s + i end
  return s
end, 100)

-- Huge but finite bounds: idx + step overflows to +inf and must finish.
check("overflow to inf", function (limit)
  local c = 0
  for i = 1.0, limit, 1e308 do c = c + 1 end
  return c
end, 1e308)

-- Lua's forprep can run a NaN limit exactly once, and skips a NaN step.
check("nan limit", function ()
  local s = 0.0
  for i = 1.0, 0.0 / 0.0 do s = s + 1 end
  return s
end)

check("nan step", function ()
  local s = 0.0
  for i = 1.0, 10.0, 0.0 / 0.0 do s = s + 1 end
  return s
end)

-- Long enough to hit the 256-iteration safepoint/yield path repeatedly.
check("safepoint", function (n)
  local s = 0.0
  for i = 1.0, n do s = s + i end
  return s
end, 100000)

-- Float arithmetic under an integer-controlled loop used to fall back
-- because the trace had no table/cdata producer; it is a mixed IR trace now.
check("integer control, float body", function (n)
  local s = 0.0
  for i = 1, n do s = s + i * 0.5 end
  return s
end, 1000)
H.check(jit.stats().ir_executed >= 1,
        "integer-controlled float arithmetic trace did not execute")

-- Float control must reach a native root and execute.
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
local function root (n)
  local s = 0.0
  for i = 1.0, n do s = s + i end
  return s
end
H.eq(root(3000), 4501500.0, "float root result")
local st = jit.stats()
H.check(st.ir_compiled >= 1, "float FORLOOP root was not compiled")
H.check(st.ir_executed >= 1, "float FORLOOP root was not executed")

-- Interior side traces inherit the float FORLOOP form: the second table
-- forces the root's array guard to exit mid-loop.
local t = {}
jit.off()
for i = 1, 20000 do t[i] = i end
jit.on()

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
local function read (tab, n)
  local s, k = 0, 1
  for i = 1.0, n do s = s + tab[k] * 2; k = k + 1 end
  return s
end
H.eq(read(t, 20000), 400020000, "array-shaped table")
local u = table.new(0, 20000)
for i = 1, 20000 do u[i] = i end
H.eq(read(u, 20000), 400020000, "hash-shaped table")
st = jit.stats()
H.check(st.ir_side_traces >= 1, "float side trace was not recorded")
H.check(st.ir_side_compiled >= 1, "float side trace was not compiled")
H.check(st.ir_side_executed >= 1, "float side trace was not executed")

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10")
jit.on()
print("jit/227_j4_float_for_native ok")
