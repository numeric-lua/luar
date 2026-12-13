-- ffi/602_ffi_packed_direct_return_convert.lua -- direct packed return rules.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F602P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F602P", {1, 2})
ffi.callback_error()

do
  local f = ffi.callback("int (struct F602P)", function () return "x" end)
  H.eq(f(p), 0, "string to int")
end

do
  H.eq(ffi.callback_error(), nil, "invalid int is not an error")
end

do
  local f = ffi.callback("int (struct F602P)", function () return 3.7 end)
  H.eq(f(p), 3, "float truncates")
end

do
  local f = ffi.callback("int (struct F602P)", function ()
    return ffi.cast("int64_t", 5)
  end)
  H.eq(f(p), 5, "cdata int")
end

do
  local f = ffi.callback("int (struct F602P)", function () return nil end)
  H.eq(f(p), 0, "nil to int")
end

print("ffi/602_ffi_packed_direct_return_convert ok")
