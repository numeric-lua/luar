-- ffi/605_ffi_packed_direct_return_64.lua -- 64-bit direct returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F605P { char c; int i; } __attribute__((packed));
typedef unsigned long long f605_u64;
typedef long long f605_i64;
]]

local p = ffi.new("struct F605P", {1, 2})

do
  local f = ffi.callback("f605_u64 (struct F605P)",
                         function () return ffi.cast("f605_u64", -1) end)
  H.eq(f(p), -1, "uint64 max as signed Lua integer")
end

do
  local f = ffi.callback("f605_i64 (struct F605P)",
                         function () return ffi.cast("f605_i64", math.mininteger) end)
  H.eq(f(p), math.mininteger, "int64 min")
end

do
  local f = ffi.callback("f605_u64 (struct F605P)",
                         function () return ffi.cast("f605_u64", ffi.cast("f605_i64", math.mininteger)) end)
  H.eq(f(p), math.mininteger, "uint64 high bit")
end

do
  local f = ffi.callback("f605_i64 (struct F605P)",
                         function () return math.maxinteger end)
  H.eq(f(p), math.maxinteger, "int64 max")
end

do
  local f = ffi.callback("unsigned int (struct F605P)",
                         function () return -1 end)
  H.eq(f(p), 4294967295, "uint32 max")
end

print("ffi/605_ffi_packed_direct_return_64 ok")
