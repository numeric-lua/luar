-- ffi/314_j2_int_bool_field_copy.lua -- J2 bool/integer field copies.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/314_j2_int_bool_field_copy: skipped (no native target)")
  return
end

ffi.cdef[[
typedef struct { _Bool b; int64_t i; int32_t z; } NF314;
]]

local function run (name, setup, f, check)
  local s = ffi.new("NF314"); s.b, s.i, s.z = false, 0, 4
  setup(s)
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  f(s, 200)
  H.check(jit.stats().tint_hits > before, name .. ": intrinsic did not run")
  check(s)
  H.eq(s.z, 4, name .. ": sibling")
end

run("int64 2", function (s) s.i = 2 end, function (o, n)
  for _ = 1, n do o.b = o.i end
end, function (s) H.eq(s.b, true, "int64 2") end)

run("int64 0", function (s) s.i = 0 end, function (o, n)
  for _ = 1, n do o.b = o.i end
end, function (s) H.eq(s.b, false, "int64 0") end)

do
  local U = ffi.new("NF314"); U.b, U.i, U.z = false, -1, 4
  local D = ffi.new("NF314"); D.b, D.i, D.z = false, 0, 4
  local function copy (o, n) for _ = 1, n do o.b = U.i end end
  jit.flush(); jit.opt.start("ir=0", "hotloop=1", "tint=1"); jit.on()
  local before = jit.stats().tint_hits
  copy(D, 200)
  H.check(jit.stats().tint_hits > before, "upvalue did not run")
  H.eq(D.b, true, "upvalue value")
  H.eq(D.z, 4, "upvalue sibling")
end

run("bool true", function (s) s.b = true end, function (o, n)
  for _ = 1, n do o.i = o.b end
end, function (s) H.eq(s.i, 1, "bool true") end)

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("ffi/314_j2_int_bool_field_copy ok")
