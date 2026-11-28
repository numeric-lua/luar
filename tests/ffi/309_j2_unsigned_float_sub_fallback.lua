-- ffi/309_j2_unsigned_float_sub_fallback.lua -- J2 unsigned cdata subtraction
-- from float/double fields keeps interpreter semantics.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/309_j2_unsigned_float_sub_fallback: skipped (no native target)")
  return
end

ffi.cdef[[
typedef struct { double d; float f; int32_t z; } NF309;
]]

local function baseline (f)
  local s = ffi.new("NF309"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  jit.off(); f(s, V, 200)
  local want = { d = s.d, f = s.f }
  jit.on()
  return want
end

local want_sub = baseline(function (o, v, n)
  for _ = 1, n do o.d = o.d - v end
end)

local want_float = baseline(function (o, v, n)
  for _ = 1, n do o.f = o.f - v end
end)

do
  local s = ffi.new("NF309"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  local function fill (o, v, n) for _ = 1, n do o.d = o.d - v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(s, V, 200)
  H.eq(s.d, want_sub.d, "double sub")
  H.eq(s.z, 4, "double sub sibling")
end

do
  local s = ffi.new("NF309"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  local function fill (o, v, n) for _ = 1, n do o.f = o.f - v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(s, V, 200)
  H.eq(s.f, want_float.f, "float sub")
  H.eq(s.z, 4, "float sub sibling")
end

do
  local U = ffi.new("NF309"); U.d, U.f, U.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  local function fill (n) for _ = 1, n do U.d = U.d - V end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  fill(200)
  H.eq(U.d, want_sub.d, "upvalue sub")
  H.eq(U.z, 4, "upvalue sibling")
end

do
  local s = ffi.new("NF309"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  local function fill (o, v, n) for _ = 1, n do o.d = o.d + v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, "add did not run")
  H.eq(s.d, 401.0, "add value")
  H.eq(s.z, 4, "add sibling")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/309_j2_unsigned_float_sub_fallback ok")
