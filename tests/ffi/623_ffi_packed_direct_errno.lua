-- ffi/623_ffi_packed_direct_errno.lua -- errno after a direct packed call.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F623P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F623P", {1, 2})

do
  ffi.errno(1)
  local f = ffi.callback("int (struct F623P)", function ()
    ffi.errno(88)
    return 1
  end)
  H.eq(f(p), 1, "direct callback result")
  H.eq(ffi.errno(), 88, "errno after direct callback")
  f:free()
end

do
  local f = ffi.callback("int (struct F623P)", function () return 2 end)
  ffi.errno(5)
  H.eq(f(p), 2, "callback without errno write")
  H.eq(ffi.errno(), 5, "outer errno preserved")
  f:free()
end

do
  local f = ffi.callback("int (struct F623P)", function () error("e623") end)
  ffi.callback_error()
  H.eq(f(p), 0, "erroring direct callback")
  H.check(ffi.callback_error():find("e623", 1, true) ~= nil, "error report")
  f:free()
end

do
  local f = ffi.callback("int (struct F623P)", function () return 3 end)
  f:free()
  H.raises(function () return f(p) end, "already freed")
end

do
  local f = ffi.callback("int (struct F623P)", function (v) return v.i end)
  H.eq(f(p), 2, "new direct callback")
  f:free()
end

print("ffi/623_ffi_packed_direct_errno ok")
