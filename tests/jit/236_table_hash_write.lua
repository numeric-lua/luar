-- jit/236_table_hash_write.lua -- live J4 TSET into hash/string keys.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/236_table_hash_write: skipped (no native target)")
  return
end

local N = 5000
local function fill_keys (t, n)
  for i = 1, n do t["k" .. i] = i end
end
local function fill_field (t, n)
  for i = 1, n do t.x = i end
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local t = {}
fill_keys(t, N)
H.eq(t.k1, 1, "string hash first")
H.eq(t.k5000, 5000, "string hash last")
H.check(jit.stats().ir_executed >= 1, "string hash trace did not execute")

local u = {}
fill_field(u, N)
H.eq(u.x, N, "field write")

local v = {}
fill_keys(v, 20000)
H.eq(v.k20000, 20000, "string hash growth")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/236_table_hash_write ok")
