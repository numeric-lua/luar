-- ffi/575_ffi_packed_direct_returns.lua -- scalar returns from the direct
-- packed-argument callback path.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F575P { char c; int i; } __attribute__((packed));
enum F575E { F575_A = 7 };
]]

local p = ffi.new("struct F575P", {1, 2})

do
  local f = ffi.callback("double (struct F575P)", function (v) return v.c + v.i end)
  H.eq(f(p), 3.0, "double return")
end

do
  local f = ffi.callback("_Bool (struct F575P)", function (v) return v.c == 1 end)
  H.eq(f(p), 1, "bool return")
end

do
  local f = ffi.callback("enum F575E (struct F575P)", function () return ffi.cast("enum F575E", 7) end)
  H.eq(f(p), 7, "enum return")
end

do
  local f = ffi.callback("int (struct F575P)", function () error("direct575") end)
  H.eq(f(p), 0, "error return")
  H.check(ffi.callback_error():find("direct575", 1, true) ~= nil, "error report")
end

do
  local f = ffi.callback("float (struct F575P)", function (v) return v.i / 2 end)
  H.eq(f(p), 1.0, "float return")
end

print("ffi/575_ffi_packed_direct_returns ok")
