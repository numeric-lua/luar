-- ffi/312_j2_int_enum_field_fill.lua -- J2 enum field fills from integer
-- cdata.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/312_j2_int_enum_field_fill: skipped (no native target)")
  return
end

ffi.cdef[[
typedef enum { EIF312 = 1 } EI312;
typedef struct { EI312 e; int32_t z; } NF312;
]]

local function run (name, scalar, value, want)
  local s = ffi.new("NF312"); s.e, s.z = 0, 4
  local V = ffi.new(scalar, value)
  local function fill (o, v, n) for _ = 1, n do o.e = v end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(s, V, 200)
  H.check(jit.stats().tint_hits > before, name .. ": intrinsic did not run")
  H.eq(s.e, want, name .. ": value")
  H.eq(s.z, 4, name .. ": sibling")
end

run("int64 7", "int64_t", 7, 7)
run("int64 -1", "int64_t", -1, 4294967295)
run("uint64 max", "uint64_t", -1, 4294967295)

do
  local s = ffi.new("NF312"); s.e, s.z = 0, 4
  local V = ffi.new("int64_t", -3)
  local function fill (n) for _ = 1, n do s.e = V end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  fill(200)
  H.check(jit.stats().tint_hits > before, "upvalue did not run")
  H.eq(s.e, 4294967293, "upvalue value")
  H.eq(s.z, 4, "upvalue sibling")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/312_j2_int_enum_field_fill ok")
