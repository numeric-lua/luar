-- jit/231_table_growth_ir.lua -- live J4 TSET growth/rehash.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/231_table_growth_ir: skipped (no native target)")
  return
end

local N = 20000
local function fill_int (t, n)
  for i = 1, n do t[i] = i end
end
local function fill_float (t, n)
  for i = 1, n do t[i] = i + 0.5 end
end
local function fill_str (t, n)
  for i = 1, n do t[i] = "v" .. i end
end
local function fill_bool (t, n)
  for i = 1, n do t[i] = (i % 2 == 0) end
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local t = {}
fill_int(t, N)
H.eq(#t, N, "integer growth length")
H.eq(t[1], 1, "integer growth first")
H.eq(t[N], N, "integer growth last")
H.check(jit.stats().ir_executed >= 1, "integer growth trace did not execute")

local f = {}
fill_float(f, N)
H.eq(#f, N, "float growth length")
H.eq(f[N], N + 0.5, "float growth last")

local s = {}
fill_str(s, 5000)
H.eq(#s, 5000, "string growth length")
H.eq(s[5000], "v5000", "string growth last")

local b = {}
fill_bool(b, 5000)
H.eq(#b, 5000, "bool growth length")
H.eq(b[5000], true, "bool growth last")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/231_table_growth_ir ok")
