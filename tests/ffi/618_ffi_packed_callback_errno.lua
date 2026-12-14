-- ffi/618_ffi_packed_callback_errno.lua -- errno writes from packed callbacks.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
struct F618P { char c; int i; } __attribute__((packed));
int helper_cb_errno618 (int (*)(struct F618P));
]]

do
  local f = ffi.callback("int (struct F618P)", function (v)
    ffi.errno(123)
    return v.c
  end)
  H.eq(lib.helper_cb_errno618(f), 123, "packed callback errno")
  f:free()
end

do
  local f = ffi.callback("int (struct F618P)", function (v)
    ffi.errno(77)
    return v.i
  end)
  H.eq(lib.helper_cb_errno618(f), 77, "second packed errno")
  f:free()
end

do
  ffi.callback_error()
  local f = ffi.callback("int (struct F618P)", function () error("e618") end)
  H.eq(lib.helper_cb_errno618(f), 0, "erroring packed callback")
  H.check(ffi.callback_error():find("e618", 1, true) ~= nil, "error report")
  f:free()
end

do
  local f = ffi.callback("int (struct F618P)", function (v)
    ffi.errno(5)
    return v.c + v.i
  end)
  local cf = ffi.cast("int (*)(struct F618P)", f)
  f:free()
  H.eq(cf(ffi.new("struct F618P", {1, 2})), 0, "tombstone after packed errno")
end

do
  local f = ffi.callback("int (struct F618P)", function (v)
    ffi.errno(9)
    return v.c
  end)
  H.eq(lib.helper_cb_errno618(f), 9, "third packed errno")
  f:free()
end

print("ffi/618_ffi_packed_callback_errno ok")
