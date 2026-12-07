-- jit/237_table_tag_side.lua -- interior side trace for a tag change in an
-- array cell of a table-root loop.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/237_table_tag_side: skipped (no native target)")
  return
end

local N = 5000
local t = {}
for i = 1, N do t[i] = i end
local function sum (t, n)
  local s = 0
  for i = 1, n do s = s + t[i] end
  return s
end

jit.flush()
jit.off()
local want_int = sum(t, N)
t[N] = 1.5
local want_float = sum(t, N)
t[N] = N
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum(t, N), want_int, "integer cell")
t[N] = 1.5
H.eq(sum(t, N), want_float, "float cell")
t[N] = N
H.eq(sum(t, N), want_int, "integer cell restored")
local st = jit.stats()
H.check(st.ir_side_traces >= 1, "tag-change side was not recorded")
H.check(st.ir_side_compiled >= 1, "tag-change side was not compiled")
H.check(st.ir_side_executed >= 1, "tag-change side was not executed")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/237_table_tag_side ok")
