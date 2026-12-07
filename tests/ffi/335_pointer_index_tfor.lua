-- ffi/335_pointer_index_tfor.lua -- index-only pointer arrays on J4 TFOR.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/335_pointer_index_tfor: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local a = ffi.new("const char *[100]")
local function sum_index (src, count, off)
  local s = 0
  for i in ffi.array_iter(src, count, off) do s = s + i end
  return s
end

H.eq(sum_index(a, 90, 10), (1 + 90) * 90 / 2, "pointer index offset")
local p = ffi.cast("const char **", a)
H.eq(sum_index(p, 100, 0), (1 + 100) * 100 / 2, "pointer source index")
H.eq(sum_index(a, 0, 100), 0, "pointer empty index")

-- Value loops still yield NULL/pointer cdata rather than indexes.
local n, nulls = 0, 0
for v in ffi.array_values(a, 10) do
  n = n + 1
  if v == nil then nulls = nulls + 1 end
end
H.eq(n, 10, "pointer values count")
H.eq(nulls, 10, "pointer values null")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no pointer index trace compiled")
H.check(st.ir_executed >= 1, "no pointer index trace executed")

print("ffi/335_pointer_index_tfor ok")
