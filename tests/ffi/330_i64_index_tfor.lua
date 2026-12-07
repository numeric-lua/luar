-- ffi/330_i64_index_tfor.lua -- index-only 64-bit iterators on J4 TFOR.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/330_i64_index_tfor: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local function sum_index (src, count, off)
  local s = 0
  for i in ffi.array_iter(src, count, off) do s = s + i end
  return s
end

local s = ffi.new("int64_t[100]")
local u = ffi.new("uint64_t[100]")
for i = 0, 99 do s[i] = i; u[i] = i end

H.eq(sum_index(s, 90, 10), (1 + 90) * 90 / 2, "int64 index offset")
H.eq(sum_index(u, 90, 10), (1 + 90) * 90 / 2, "uint64 index offset")

local sp = ffi.cast("int64_t *", s)
local up = ffi.cast("uint64_t *", u)
H.eq(sum_index(sp, 100, 0), (1 + 100) * 100 / 2, "int64 pointer index")
H.eq(sum_index(up, 100, 0), (1 + 100) * 100 / 2, "uint64 pointer index")

-- Value loops still produce cdata and stay on the interpreter path.
local n, last = 0, nil
for v in ffi.array_values(s) do
  n = n + 1
  last = v
end
H.eq(n, 100, "int64 values count")
H.eq(type(last), "cdata", "int64 values cdata")
H.eq(tonumber(last), 99, "int64 values last")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no int64 index trace compiled")
H.check(st.ir_executed >= 1, "no int64 index trace executed")

print("ffi/330_i64_index_tfor ok")
