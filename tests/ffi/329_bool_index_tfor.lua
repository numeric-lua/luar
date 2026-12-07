-- ffi/329_bool_index_tfor.lua -- index-only bool iterators on J4 TFOR.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/329_bool_index_tfor: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local a = ffi.new("_Bool[100]", true)

local function sum_index (src, count, off)
  local s = 0
  for i in ffi.array_iter(src, count, off) do s = s + i end
  return s
end

-- Offset slice: 10..99 inclusive.
H.eq(sum_index(a, 90, 10), (1 + 90) * 90 / 2, "bool index offset")
local p = ffi.cast("_Bool *", a)
H.eq(sum_index(p, 90, 10), (1 + 90) * 90 / 2, "bool pointer index offset")

-- False elements do not affect an index-only loop.
for i = 0, 99, 2 do a[i] = false end
H.eq(sum_index(a, 100, 0), (1 + 100) * 100 / 2, "bool false index")

-- Empty slices still finish correctly.
H.eq(sum_index(a, 0, 100), 0, "bool empty index")

-- Value loops keep the bool conversion and are not replaced by the
-- integer index path.
local yes, no = 0, 0
for v in ffi.array_values(a) do
  if v then yes = yes + 1 else no = no + 1 end
end
H.eq(yes, 50, "bool values true")
H.eq(no, 50, "bool values false")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no bool index trace compiled")
H.check(st.ir_executed >= 1, "no bool index trace executed")

print("ffi/329_bool_index_tfor ok")
