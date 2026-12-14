-- ffi/619_ffi_packed_return_errno.lua -- errno from packed-return callbacks.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
struct F619P { char c; int i; } __attribute__((packed));
struct F619P helper_cb_errno619 (struct F619P (*)(struct F619P));
]]

do
  local f = ffi.callback("struct F619P (struct F619P)", function (v)
    ffi.errno(123)
    return ffi.new("struct F619P", {v.c + 1, v.i})
  end)
  local r = lib.helper_cb_errno619(f)
  H.eq(r.c, 2, "packed return char")
  H.eq(ffi.errno(), 123, "packed return errno")
  f:free()
end

do
  local f = ffi.callback("struct F619P (struct F619P)", function (v)
    ffi.errno(45)
    return ffi.new("struct F619P", {v.c, v.i + 1})
  end)
  local r = lib.helper_cb_errno619(f)
  H.eq(r.i, 3, "second packed return")
  H.eq(ffi.errno(), 45, "second errno")
  f:free()
end

do
  ffi.callback_error()
  local f = ffi.callback("struct F619P (struct F619P)", function () error("e619") end)
  local r = lib.helper_cb_errno619(f)
  H.eq(r.c, 0, "erroring packed return zero")
  H.eq(ffi.errno(), 0, "erroring callback leaves errno")
  H.check(ffi.callback_error():find("e619", 1, true) ~= nil, "error report")
  f:free()
end

do
  local f = ffi.callback("struct F619P (struct F619P)", function (v) return v end)
  f:free()
  H.raises(function () return f(ffi.new("struct F619P", {1, 2})) end, "already freed")
end

do
  local f = ffi.callback("struct F619P (struct F619P)", function (v)
    ffi.errno(7)
    return ffi.new("struct F619P", {v.c, 5})
  end)
  local r = lib.helper_cb_errno619(f)
  H.eq(r.i, 5, "third packed return")
  H.eq(ffi.errno(), 7, "third errno")
  f:free()
end

print("ffi/619_ffi_packed_return_errno ok")
