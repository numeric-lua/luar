-- ffi/324_array_offsets_jit.lua -- bulk array offsets through the J4 loop
-- fast path.  The loop body runs often enough to trace both in the
-- interpreter and with jit.opt hotloop=1.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/324_array_offsets_jit: skipped (no native target)")
  return
end

local a = ffi.new("int32_t[64]")
for i = 0, 63 do a[i] = i + 1 end

local function sum_iter (count, off)
  local s = 0
  for i, v in ffi.array_iter(a, count, off) do
    s = s + v * 1000 + i
  end
  return s
end

local function sum_values (count, off)
  local s = 0
  for v in ffi.array_values(a, count, off) do s = s + v end
  return s
end

local function sum_numbers (count, off)
  local s = 0
  for v in ffi.array_numbers(a, count, off) do s = s + v end
  return s
end

local want_iter = (41 + 64) * 24 / 2 * 1000 + (1 + 24) * 24 / 2
H.eq(sum_iter(nil, 40), want_iter, "iter offset interpreted")
H.eq(sum_values(nil, 40), (41 + 64) * 24 / 2, "values offset interpreted")
H.eq(sum_numbers(nil, 40), (41 + 64) * 24 / 2, "numbers offset interpreted")

-- Trace the same loops; the fast path must keep the advanced base and the
-- slice-relative index.
if jit and jit.opt then
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
end
for _ = 1, 3 do
  H.eq(sum_iter(nil, 40), want_iter, "iter offset traced")
  H.eq(sum_values(nil, 40), (41 + 64) * 24 / 2, "values offset traced")
  H.eq(sum_numbers(nil, 40), (41 + 64) * 24 / 2, "numbers offset traced")
end

if jit and jit.stats then
  local st = jit.stats()
  H.check(st.ir_compiled >= 1, "no offset TFOR trace compiled")
  H.check(st.ir_executed >= 1, "no offset TFOR trace executed")
end

-- Materialising and pointer forms share the offset rules.
local t = ffi.array_number_table(a, 24, 40)
H.eq(#t, 24, "number_table offset traced length")
H.eq(t[1], 41, "number_table offset traced first")
H.eq(t[24], 64, "number_table offset traced last")

local p = ffi.cast("int32_t *", a)
local ps = 0
for _, v in ffi.array_iter(p, 24, 40) do ps = ps + v end
H.eq(ps, (41 + 64) * 24 / 2, "pointer offset traced")

-- Untraced and traced bounds still use the same slice length.
H.raises(function () ffi.array_iter(a, 25, 40) end, "count exceeds array")
H.raises(function () ffi.array_number_table(p) end, "count required")

print("ffi/324_array_offsets_jit ok")
