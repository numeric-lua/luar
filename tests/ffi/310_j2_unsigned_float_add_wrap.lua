-- ffi/310_j2_unsigned_float_add_wrap.lua -- J2 unsigned cdata addition on
-- float/double fields near UINT64_MAX.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/310_j2_unsigned_float_add_wrap: skipped (no native target)")
  return
end

ffi.cdef[[
typedef struct { double d; float f; int32_t z; } NF310;
]]

do
  local s = ffi.new("NF310"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  local function fill (o, v, n) for _ = 1, n do o.d = o.d + v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, "normal add did not run")
  H.eq(s.d, 401.0, "normal add")
  H.eq(s.z, 4, "normal sibling")
end

local function baseline (f)
  local s = ffi.new("NF310"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", -1)
  jit.off(); f(s, V, 2)
  local want = { d = s.d, f = s.f }
  jit.on()
  return want
end

local want_d = baseline(function (o, v, n)
  for _ = 1, n do o.d = o.d + v end
end)
local want_f = baseline(function (o, v, n)
  for _ = 1, n do o.f = o.f + v end
end)

do
  local s = ffi.new("NF310"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", -1)
  local function fill (o, v, n) for _ = 1, n do o.d = o.d + v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(s, V, 2)
  H.eq(s.d, want_d.d, "uint64 max double")
  H.eq(s.z, 4, "uint64 max sibling")
end

do
  local s = ffi.new("NF310"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", -1)
  local function fill (o, v, n) for _ = 1, n do o.f = o.f + v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(s, V, 2)
  H.eq(s.f, want_f.f, "uint64 max float")
  H.eq(s.z, 4, "uint64 max float sibling")
end

do
  local U = ffi.new("NF310"); U.d, U.f, U.z = 1, 1, 4
  local V = ffi.new("uint64_t", -1)
  local function fill (n) for _ = 1, n do U.d = U.d + V end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(2)
  H.eq(U.d, want_d.d, "upvalue uint64 max")
  H.eq(U.z, 4, "upvalue sibling")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/310_j2_unsigned_float_add_wrap ok")
