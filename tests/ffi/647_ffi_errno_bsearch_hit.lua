-- ffi/647_ffi_errno_bsearch_hit.lua -- bsearch hit plus comparator errno.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

pcall(ffi.cdef, "void *bsearch (const void *, const void *, size_t, size_t, int (*)(const void *, const void *));")
local arr = ffi.new("int[3]", {1, 3, 5})
local key = ffi.new("int[1]", {3})
local cmp = ffi.cast("int (*)(const void *, const void *)", function (x, y)
  ffi.errno(66)
  local l = ffi.cast("const int *", x)[0]
  local r = ffi.cast("const int *", y)[0]
  return l < r and -1 or (l > r and 1 or 0)
end)

do
  ffi.errno(0)
  local hit = ffi.C.bsearch(key, arr, 3, ffi.sizeof("int"), cmp)
  H.check(hit ~= nil, "hit non-nil")
  H.eq(ffi.cast("int *", hit)[0], 3, "hit value")
  H.eq(ffi.errno(), 66, "comparator errno")
end

do
  H.eq(ffi.errno(0), 66, "setter returns comparator errno")
  H.eq(ffi.errno(), 0, "reset")
end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  H.eq(f(1), 1, "callback works")
  f:free()
end

do
  H.eq(ffi.errno(), 0, "errno still zero")
end

print("ffi/647_ffi_errno_bsearch_hit ok")
