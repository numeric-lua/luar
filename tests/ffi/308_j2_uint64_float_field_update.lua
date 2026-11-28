-- ffi/308_j2_uint64_float_field_update.lua -- J2 float/double field updates
-- from uint64 cdata scalars.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/308_j2_uint64_float_field_update: skipped (no native target)")
  return
end

ffi.cdef[[
typedef struct { double d; float f; int32_t z; } NF308;
]]

local function run (name, f, get, want)
  local s = ffi.new("NF308"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 2)
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  f(s, V, 200)
  H.check(jit.stats().tint_hits > before, name .. ": intrinsic did not run")
  H.eq(get(s), want, name .. ": value")
  H.eq(s.z, 4, name .. ": sibling")
end

run("double add", function (o, v, n)
  for _ = 1, n do o.d = o.d + v end
end, function (s) return s.d end, 401.0)

run("float add", function (o, v, n)
  for _ = 1, n do o.f = o.f + v end
end, function (s) return s.f end, 401.0)

do
  local s = ffi.new("NF308"); s.d, s.f, s.z = 1, 1, 4
  local V = ffi.new("uint64_t", 0)
  local function fill (o, v, n) for _ = 1, n do o.d = o.d + v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, "zero did not run")
  H.eq(s.d, 1.0, "zero value")
  H.eq(s.z, 4, "zero sibling")
end

do
  local U = ffi.new("NF308"); U.d, U.f, U.z = 1, 1, 4
  local V = ffi.new("uint64_t", 3)
  local function fill (n) for _ = 1, n do U.d = U.d + V end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(200)
  H.check(jit.stats().tint_hits > before, "upvalue did not run")
  H.eq(U.d, 601.0, "upvalue value")
  H.eq(U.z, 4, "upvalue sibling")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/308_j2_uint64_float_field_update ok")
