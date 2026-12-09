-- ffi/526_ffi_qsort.lua -- qsort with a Lua comparator.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void qsort (void *, size_t, size_t, int (*)(const void *, const void *));
]]

local calls = 0
local cmp = ffi.cast("int (*)(const void *, const void *)", function (x, y)
  calls = calls + 1
  local a = ffi.cast("const int *", x)[0]
  local b = ffi.cast("const int *", y)[0]
  if a < b then return -1 end
  if a > b then return 1 end
  return 0
end)

local function sorted (t)
  local a = ffi.new("int[4]", t)
  ffi.C.qsort(a, 4, ffi.sizeof("int"), cmp)
  return a[0], a[1], a[2], a[3]
end

do
  local a, b, c, d = sorted({3, 1, 4, 2})
  H.eq(a, 1, "sort first")
  H.eq(b, 2, "sort second")
  H.eq(c, 3, "sort third")
  H.eq(d, 4, "sort fourth")
end

do
  H.check(calls > 0, "comparator called")
end

do
  local a, b, c, d = sorted({1, 2, 3, 4})
  H.eq(a, 1, "sorted input first")
  H.eq(d, 4, "sorted input last")
end

do
  local a, b, c, d = sorted({9, 7, 5, 1})
  H.eq(a, 1, "reverse first")
  H.eq(b, 5, "reverse second")
  H.eq(c, 7, "reverse third")
  H.eq(d, 9, "reverse last")
end

do
  local a = ffi.new("int[1]", {6})
  ffi.C.qsort(a, 1, ffi.sizeof("int"), cmp)
  H.eq(a[0], 6, "single element")
end

print("ffi/526_ffi_qsort ok")
