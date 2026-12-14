-- ffi/620_ffi_mixed_callback_errno.lua -- errno from mixed packed callbacks.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
struct F620P { char c; int i; } __attribute__((packed));
int helper_cb_errno620 (int (*)(struct F620P, int));
]]

do
  local f = ffi.callback("int (struct F620P, int)", function (v, n)
    ffi.errno(12)
    return v.c + n
  end)
  H.eq(lib.helper_cb_errno620(f), 12, "mixed callback errno")
  f:free()
end

do
  local f = ffi.callback("int (struct F620P, int)", function (v, n)
    ffi.errno(34)
    return v.i * n
  end)
  H.eq(lib.helper_cb_errno620(f), 34, "second mixed errno")
  f:free()
end

do
  ffi.callback_error()
  local f = ffi.callback("int (struct F620P, int)", function () error("e620") end)
  H.eq(lib.helper_cb_errno620(f), 0, "erroring mixed callback")
  H.check(ffi.callback_error():find("e620", 1, true) ~= nil, "error report")
  f:free()
end

do
  local f = ffi.callback("int (struct F620P, int)", function (v, n)
    ffi.errno(56)
    return v.c
  end)
  H.eq(lib.helper_cb_errno620(f), 56, "third mixed errno")
  f:free()
end

do
  local f = ffi.callback("int (struct F620P, int)", function (v, n)
    return v.i
  end)
  f:free()
  H.raises(function () return f(ffi.new("struct F620P", {1, 2}), 3) end,
           "already freed")
end

print("ffi/620_ffi_mixed_callback_errno ok")
