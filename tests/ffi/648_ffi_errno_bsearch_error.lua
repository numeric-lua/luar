-- ffi/648_ffi_errno_bsearch_error.lua -- errno before a bsearch comparator error.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "void *bsearch (const void *, const void *, size_t, size_t, int (*)(const void *, const void *));")
local arr = ffi.new("int[3]", {1, 3, 5})
local key = ffi.new("int[1]", {2})
local cmp = ffi.cast("int (*)(const void *, const void *)", function ()
  ffi.errno(44)
  error("e648")
end)
ffi.callback_error()
ffi.errno(0)

do
  local hit = ffi.C.bsearch(key, arr, 3, ffi.sizeof("int"), cmp)
  H.check(hit ~= nil, "erroring comparator treated as equal")
end

do H.eq(ffi.errno(), 44, "errno written before error remains") end

do
  H.check(ffi.callback_error():find("e648", 1, true) ~= nil, "error report")
end

do
  H.eq(ffi.errno(0), 44, "setter returns comparator errno")
  H.eq(ffi.errno(), 0, "reset")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/648_ffi_errno_bsearch_error ok")
