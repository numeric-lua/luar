-- jit/229_table_fuzz.lua -- deterministic differential fuzz for J4 table
-- roots and interior array->hash side traces.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/229_table_fuzz: skipped (no native target)")
  return
end

math.randomseed(0x229)
local N = 4000

local function make_array (n, float)
  local t = {}
  for i = 1, n do
    t[i] = float and (i * 0.5 - 3) or (i * 7 - 100)
  end
  return t
end

local function make_hash (n, float)
  local t = table.new(0, n)
  for i = 1, n do
    t[i] = float and (i * 0.25 + 1) or (i * 3 + 5)
  end
  return t
end

local function sum_arr (t, n)
  local s = 0
  for i = 1, n do s = s + t[i] end
  return s
end

local function sum_scale (t, n)
  local s = 0
  for i = 1, n do s = s + t[i] * 2 end
  return s
end

local function sum_pair (a, b, n)
  local s = 0
  for i = 1, n do s = s + a[i] + b[i] * 2 end
  return s
end

-- Reference first, then every shape through the same Proto so the root is
-- reused or the side linker records an interior segment.
for trial = 1, 600 do
  local float = (trial % 3 == 0)
  local a = make_array(N, float)
  local h = make_hash(N, float)
  local b = make_array(N, float)
  local hb = make_hash(N, float)
  local funcs = { sum_arr, sum_scale }
  local f = funcs[(trial - 1) % #funcs + 1]

  jit.flush()
  jit.off()
  local wa = f(a, N)
  local wh = f(h, N)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(f(a, N), wa, "array case " .. trial)
  H.eq(f(h, N), wh, "hash case " .. trial)
  H.eq(f(a, N), wa, "array again " .. trial)

  jit.flush()
  jit.off()
  local wab = sum_pair(a, b, N)
  local whb = sum_pair(a, hb, N)
  local whb2 = sum_pair(h, b, N)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(sum_pair(a, b, N), wab, "pair array " .. trial)
  H.eq(sum_pair(a, hb, N), whb, "pair hash-side " .. trial)
  H.eq(sum_pair(h, b, N), whb2, "pair array/hash shape reuse " .. trial)
  if trial % 23 == 0 then
    collectgarbage("step", 1)
  end
end

-- A float table field and a mixed-cell body.
local t = {x = 1.5}
local function field (obj)
  local s = 0.0
  for _ = 1, 4000 do s = s + obj.x end
  return s
end
jit.flush()
jit.off()
local wf = field(t)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(field(t), wf, "float field")
t.x = 2.5
H.eq(field(t), 10000.0, "float field mutation")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/229_table_fuzz ok")
