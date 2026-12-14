-- ffi/621_ffi_mixed_return_errno.lua -- errno from mixed callbacks returning
-- a packed struct.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
struct F621P { char c; int i; } __attribute__((packed));
struct F621P helper_cb_errno621 (struct F621P (*)(int, struct F621P));
]]

do
  local f = ffi.callback("struct F621P (int, struct F621P)",
                         function (n, v)
                           ffi.errno(21)
                           return ffi.new("struct F621P", {v.c + n, v.i})
                         end)
  local r = lib.helper_cb_errno621(f)
  H.eq(r.c, 7, "mixed return char")
  H.eq(ffi.errno(), 21, "mixed return errno")
  f:free()
end

do
  local f = ffi.callback("struct F621P (int, struct F621P)",
                         function (n, v)
                           ffi.errno(43)
                           return ffi.new("struct F621P", {v.c, v.i + n})
                         end)
  local r = lib.helper_cb_errno621(f)
  H.eq(r.i, 8, "second mixed return")
  H.eq(ffi.errno(), 43, "second errno")
  f:free()
end

do
  ffi.callback_error()
  local f = ffi.callback("struct F621P (int, struct F621P)",
                         function () error("e621") end)
  local r = lib.helper_cb_errno621(f)
  H.eq(r.c, 0, "erroring mixed return zero")
  H.eq(ffi.errno(), 0, "erroring callback leaves errno")
  H.check(ffi.callback_error():find("e621", 1, true) ~= nil, "error report")
  f:free()
end

do
  local f = ffi.callback("struct F621P (int, struct F621P)",
                         function (n, v)
                           ffi.errno(64)
                           return ffi.new("struct F621P", {v.c, v.i})
                         end)
  local r = lib.helper_cb_errno621(f)
  H.eq(r.c, 5, "third mixed return")
  H.eq(ffi.errno(), 64, "third errno")
  f:free()
end

do
  local f = ffi.callback("struct F621P (int, struct F621P)",
                         function (n, v) return v end)
  f:free()
  H.raises(function ()
    return f(1, ffi.new("struct F621P", {1, 2}))
  end, "already freed")
end

print("ffi/621_ffi_mixed_return_errno ok")
