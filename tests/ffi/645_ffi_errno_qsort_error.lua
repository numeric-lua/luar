-- ffi/645_ffi_errno_qsort_error.lua -- errno written before a comparator error.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "void qsort (void *, size_t, size_t, int (*)(const void *, const void *));")
local a = ffi.new("int[2]", {2, 1})
local cmp = ffi.cast("int (*)(const void *, const void *)", function ()
  ffi.errno(44)
  error("e645")
end)
ffi.callback_error()
ffi.errno(0)
ffi.C.qsort(a, 2, ffi.sizeof("int"), cmp)

do
  H.eq(a[0], 2, "first element retained")
  H.eq(a[1], 1, "second element retained")
end

do H.eq(ffi.errno(), 44, "errno written before error remains") end

do
  H.check(ffi.callback_error():find("e645", 1, true) ~= nil, "error report")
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

print("ffi/645_ffi_errno_qsort_error ok")
