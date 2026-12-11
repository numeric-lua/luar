-- ffi/569_ffi_callback_large_aggregate.lua -- large aggregate returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F569_128 { int v[32]; };
struct F569_256 { int v[64]; };
struct F569_Same { int a; int b; };
struct F569_Other { int x; int y; };
union F569_U { int i; double d; };
]]

do
  local f = ffi.callback("struct F569_128 (void)", function ()
    local s = ffi.new("struct F569_128")
    s.v[31] = 128
    return s
  end)
  H.eq(f().v[31], 128, "128-byte return")
end

do
  local f = ffi.callback("struct F569_256 (void)", function ()
    local s = ffi.new("struct F569_256")
    s.v[63] = 256
    return s
  end)
  H.eq(f().v[63], 256, "256-byte return")
end

do
  local f = ffi.callback("union F569_U (void)", function ()
    return ffi.new("union F569_U", {i = 77})
  end)
  H.eq(f().i, 77, "union return")
end

do
  local f = ffi.callback("struct F569_Same (void)", function ()
    return ffi.new("struct F569_Other", {3, 4})
  end)
  local r = f()
  H.eq(r.a, 3, "same-size struct accepted")
  H.eq(r.b, 4, "same-size second field")
end

do
  ffi.callback_error()
  local f = ffi.callback("struct F569_Same (void)", function ()
    return ffi.new("union F569_U", {i = 1})
  end)
  local r = f()
  H.eq(r.a, 0, "wrong kind zeroed")
  H.check(ffi.callback_error():find("incompatible aggregate", 1, true) ~= nil,
          "wrong kind error")
end

print("ffi/569_ffi_callback_large_aggregate ok")
