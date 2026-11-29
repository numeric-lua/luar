-- jit/224_tfor_int64_ir.lua -- signed int64 array_numbers is a J4 TFOR root;
-- unsigned 64-bit values stay exact on the interpreter/fallback path.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("jit/224_tfor_int64_ir: skipped (FFI unavailable)")
  return
end
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/224_tfor_int64_ir: skipped (no native target)")
  return
end

local N = 100000
local A = ffi.new("int64_t[?]", N)
for i = 0, N - 1 do A[i] = (i % 1000) * 1000003 - 500000000 end

local function sum_signed (a, n)
  local s = 0
  for v in ffi.array_numbers(a, n) do s = s + v end
  return s
end

jit.flush()
jit.off()
local want = sum_signed(A, N)

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_signed(A, N), want, "signed int64 result")
local st = jit.stats()
H.check(st.ir_compiled >= 1, "signed int64 trace was not compiled")
H.check(st.ir_executed >= 1, "signed int64 trace did not run")

-- Signed values at the integer limits are still exact.
local E = ffi.new("int64_t[3]")
E[0] = math.mininteger
E[1] = -1
E[2] = math.maxinteger
local want_e = math.mininteger - 1 + math.maxinteger
jit.flush()
jit.off()
H.eq(sum_signed(E, 3), want_e, "limits interpreted")
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_signed(E, 3), want_e, "limits traced")

-- Unsigned values above maxinteger must not be treated as signed int64.
local U = ffi.new("uint64_t[4]")
U[0], U[1], U[2], U[3] = 1, 2, 2^63, 2^63
local function sum_unsigned (a, n)
  local s = 0.0
  for v in ffi.array_numbers(a, n) do s = s + v end
  return s
end
jit.flush()
jit.off()
local want_u = sum_unsigned(U, 4)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_unsigned(U, 4), want_u, "unsigned fallback exact")

-- Trace reuse across widths: the int32 trace must reject an int16 state
-- rather than read 4-byte elements with the recorded width.
local function sum_values (a, n)
  local s = 0
  for v in ffi.array_values(a, n) do s = s + v end
  return s
end
local W32 = ffi.new("int32_t[4]", {1, 2, 3, 4})
local W16 = ffi.new("int16_t[4]", {10, 20, 30, 40})
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_values(W32, 4), 10, "width int32 trace")
H.eq(sum_values(W16, 4), 100, "width int16 fallback")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/224_tfor_int64_ir ok")
