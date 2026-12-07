-- jit/253_table_float_k_tag.lua -- TGETF + float K must exit cleanly when
-- a cell changes between float and integer.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/253_table_float_k_tag: skipped (no native target)")
  return
end

local N = 1000
local t = {}
for i = 1, N do t[i] = i + 0.5 end
local function f (n)
  local s = 0.0
  for i = 1, n do s = s + (t[i] + 2.5) end
  return s
end

jit.flush()
jit.off()
local wf = f(N)
t[500] = 500
local wi = f(N)
t[500] = 500.5
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(f(N), wf, "all float")
t[500] = 500
H.eq(f(N), wi, "one integer cell")
H.eq(math.type(f(10)), "float", "mixed result type")
t[500] = 500.5
H.eq(f(N), wf, "float restored")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/253_table_float_k_tag ok")
