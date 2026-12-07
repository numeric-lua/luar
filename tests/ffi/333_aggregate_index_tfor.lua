-- ffi/333_aggregate_index_tfor.lua -- index-only aggregate iterators on J4.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/333_aggregate_index_tfor: skipped (no native target)")
  return
end

ffi.cdef[[
typedef struct { int x; } F333_Item;
typedef union { int i; } F333_Word;
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local a = ffi.new("F333_Item[100]", {{x = 1}})
local u = ffi.new("F333_Word[100]", {{i = 2}})

local function sum_index (src, count, off)
  local s = 0
  for i in ffi.array_iter(src, count, off) do s = s + i end
  return s
end

H.eq(sum_index(a, 90, 10), (1 + 90) * 90 / 2, "struct index offset")
H.eq(sum_index(u, 100, 0), (1 + 100) * 100 / 2, "union index")
local p = ffi.cast("F333_Item *", a)
H.eq(sum_index(p, 100, 0), (1 + 100) * 100 / 2, "struct pointer index")
H.eq(sum_index(a, 0, 100), 0, "struct empty index")

-- Value loops keep reference semantics and are not replaced by the
-- index-only path.
local n, sum = 0, 0
for _, v in ffi.array_iter(a) do
  n = n + 1
  sum = sum + v.x
end
H.eq(n, 100, "struct values count")
H.eq(sum, 100, "struct values fields")
local t = ffi.array_totable(a, 2, 98)
H.eq(t[2].x, 1, "struct totable offset")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no aggregate index trace compiled")
H.check(st.ir_executed >= 1, "no aggregate index trace executed")

print("ffi/333_aggregate_index_tfor ok")
