-- jit/223_tfor_bulk_ir.lua -- J4 roots a generic-for loop on OP_TFORLOOP
-- when its TFORCALL targets a bulk FFI iterator (array_values/array_iter/
-- array_numbers).  The trace runs the same VM fast path for the remaining
-- elements and exits when the iterator is exhausted.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("jit/223_tfor_bulk_ir: skipped (FFI unavailable)")
  return
end
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/223_tfor_bulk_ir: skipped (no native target)")
  return
end

local N = 1000
local I = ffi.new("int32_t[?]", N)
local U = ffi.new("uint16_t[?]", N)
local D = ffi.new("double[?]", N)
local F = ffi.new("float[?]", N)
for i = 0, N - 1 do
  I[i] = i * 7 - 3000
  U[i] = (i * 13) % 65536
  D[i] = i * 0.5 - 17.25
  F[i] = i * 0.25 - 3.5
end

local function bits (x) return string.pack("d", x) end
local function same (a, b)
  if math.type(a) ~= math.type(b) then return false end
  if math.type(a) == "float" then
    if a ~= a and b ~= b then return true end
    return bits(a) == bits(b)
  end
  return a == b
end

local function sum_values (a, n)
  local s = 0
  for v in ffi.array_values(a, n) do s = s + v end
  return s
end

local function sum_values_f (a, n)
  local s = 0.0
  for v in ffi.array_values(a, n) do s = s + v end
  return s
end

local function sum_iter (a, n)
  local s = 0
  for i, v in ffi.array_iter(a, n) do s = s + v + i % 7 end
  return s
end

local function sum_numbers (a, n)
  local s = 0
  for v in ffi.array_numbers(a, n) do s = s + v end
  return s
end

local function sum_values2 (a, n)
  local s = 0
  for v, extra in ffi.array_values(a, n) do
    H.check(extra == nil, "array_values second result")
    s = s + v
  end
  return s
end

local function sum_iter1 (a, n)
  local s = 0
  for i in ffi.array_iter(a, n) do s = s + i end
  return s
end

local function sum_offset (a, n, base)
  local s = base
  for v in ffi.array_values(a, n) do s = s + v end
  return s
end

-- Reference results without any native code.
jit.flush()
jit.off()
local want_i = sum_values(I, N)
local want_u = sum_values(U, N)
local want_d = sum_values_f(D, N)
local want_f = sum_values_f(F, N)
local want_iter = sum_iter(I, N)
local want_num = sum_numbers(I, N)
local want_values2 = sum_values2(I, N)
local want_iter1 = 0
for i = 1, N do want_iter1 = want_iter1 + i end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

H.check(same(sum_values(I, N), want_i), "int32 array_values")
H.check(same(sum_values(U, N), want_u), "uint16 array_values")
H.check(same(sum_values_f(D, N), want_d), "double array_values")
H.check(same(sum_values_f(F, N), want_f), "float array_values")
H.check(same(sum_iter(I, N), want_iter), "array_iter two variables")
H.check(same(sum_numbers(I, N), want_num), "array_numbers int32")
H.check(same(sum_values2(I, N), want_values2), "array_values two variables")
H.check(same(sum_iter1(I, N), want_iter1), "array_iter index-only")

local st = jit.stats()
H.check(st.ir_compiled >= 1, "no TFOR trace compiled")
H.check(st.ir_executed >= 1, "no TFOR trace ran to completion")

-- Calling the same Proto again builds a new iterator closure per call; the
-- cached trace must stay valid and produce the same result.
H.check(same(sum_values(I, N), want_i), "repeat call reuses trace")
H.check(same(sum_values_f(D, N), want_d), "repeat call, float")

-- A different accumulator base changes the recorded slot value, not the
-- element shape: the entry guards must reject and the interpreter must win.
H.check(same(sum_offset(I, N, 5), want_i + 5), "different accumulator value")
H.check(same(sum_offset(I, N, 0.5), 0.5 + want_i), "float accumulator")

-- The same loop body driven by a Lua iterator is not a bulk iterator.  The
-- helper declines every step, so the interpreter must produce the result.
local function lua_iter (a)
  local i = 0
  return function ()
    if i >= #a then return nil end
    i = i + 1
    return a[i]
  end
end
local function sum_generic (it)
  local s = 0
  for v in it do s = s + v end
  return s
end
local array = {}
for i = 1, N do array[i] = i * 7 - 3000 end
local want_lua = 0
for i = 1, N do want_lua = want_lua + array[i] end
H.check(same(sum_generic(lua_iter(array)), want_lua), "lua iterator fallback")

-- Empty and single-element arrays.
local Z = ffi.new("int32_t[?]", 0)
H.check(same(sum_values(Z, 0), 0), "empty array")
local One = ffi.new("int32_t[?]", 1)
One[0] = 42
H.check(same(sum_values(One, 1), 42), "single element")
H.check(same(sum_iter(One, 1), 42 + 1 % 7), "single element array_iter")

-- Signed 8-byte array_numbers values are covered by
-- jit/224_tfor_int64_ir.lua; unsigned 64-bit values can switch between
-- integer and float and stay exact through the fallback here.
local Q = ffi.new("int64_t[?]", 8)
for i = 0, 7 do Q[i] = -(i * 1000000007) end
local want_q = 0
for i = 0, 7 do want_q = want_q - i * 1000000007 end
local function sum_q (a, n)
  local s = 0
  for v in ffi.array_numbers(a, n) do s = s + v end
  return s
end
H.check(same(sum_q(Q, 8), want_q), "int64 array_numbers fallback")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/223_tfor_bulk_ir ok")
