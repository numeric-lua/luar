-- ffi/644_ffi_errno_qsort.lua -- errno set by a qsort comparator.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "void qsort (void *, size_t, size_t, int (*)(const void *, const void *));")
local a = ffi.new("int[2]", {2, 1})
local cmp = ffi.cast("int (*)(const void *, const void *)", function (x, y)
  ffi.errno(77)
  local l = ffi.cast("const int *", x)[0]
  local r = ffi.cast("const int *", y)[0]
  return l < r and -1 or (l > r and 1 or 0)
end)

do
  ffi.errno(0)
  ffi.C.qsort(a, 2, ffi.sizeof("int"), cmp)
  H.eq(a[0], 1, "sorted first")
  H.eq(a[1], 2, "sorted second")
end

do H.eq(ffi.errno(), 77, "comparator errno visible") end

do
  H.eq(ffi.errno(0), 77, "setter returns comparator errno")
  H.eq(ffi.errno(), 0, "reset")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

print("ffi/644_ffi_errno_qsort ok")
