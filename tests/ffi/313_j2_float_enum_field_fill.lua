-- ffi/313_j2_float_enum_field_fill.lua -- J2 enum field fills from floating
-- cdata.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/313_j2_float_enum_field_fill: skipped (no native target)")
  return
end

ffi.cdef[[
typedef enum { EFE313 = 1 } EF313;
typedef struct { EF313 e; int32_t z; } NF313;
]]

local function run (name, scalar, value, want)
  local s = ffi.new("NF313"); s.e, s.z = 0, 4
  local V = ffi.new(scalar, value)
  local function fill (o, v, n) for _ = 1, n do o.e = v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, name .. ": intrinsic did not run")
  H.eq(s.e, want, name .. ": value")
  H.eq(s.z, 4, name .. ": sibling")
end

run("double 7.9", "double", 7.9, 7)
run("float -1", "float", -1.0, 4294967295)

do
  local s = ffi.new("NF313"); s.e, s.z = 0, 4
  local V = ffi.new("double", 9.9)
  local function fill (n) for _ = 1, n do s.e = V end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(200)
  H.check(jit.stats().tint_hits > before, "upvalue did not run")
  H.eq(s.e, 9, "upvalue value")
  H.eq(s.z, 4, "upvalue sibling")
end

do
  local s = ffi.new("NF313"); s.e, s.z = 0, 4
  local V = ffi.new("double", 0.9)
  local function fill (o, v, n) for _ = 1, n do o.e = v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, "fraction did not run")
  H.eq(s.e, 0, "fraction value")
  H.eq(s.z, 4, "fraction sibling")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/313_j2_float_enum_field_fill ok")
