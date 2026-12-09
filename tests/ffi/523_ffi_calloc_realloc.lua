-- ffi/523_ffi_calloc_realloc.lua -- calloc/realloc through FFI.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void *calloc (size_t, size_t);
void *realloc (void *, size_t);
void free (void *);
]]

local isz = ffi.sizeof("int")

do
  local p = ffi.cast("int *", ffi.C.calloc(4, isz))
  H.eq(p[0], 0, "calloc first zero")
  H.eq(p[3], 0, "calloc last zero")
  ffi.C.free(p)
end

do
  local p = ffi.cast("int *", ffi.C.calloc(2, isz))
  p[0], p[1] = 3, 4
  H.eq(p[0] + p[1], 7, "calloc writes")
  ffi.C.free(p)
end

do
  local p = ffi.cast("int *", ffi.C.calloc(2, isz))
  p[0], p[1] = 5, 6
  local q = ffi.cast("int *", ffi.C.realloc(p, 8 * isz))
  H.eq(q[0], 5, "realloc preserves first")
  H.eq(q[1], 6, "realloc preserves second")
  q[7] = 7
  H.eq(q[7], 7, "realloc tail writable")
  ffi.C.free(q)
end

do
  local p = ffi.cast("int *", ffi.C.calloc(1, isz))
  p[0] = 9
  local q = ffi.cast("int *", ffi.C.realloc(p, isz))
  H.eq(q[0], 9, "same-size realloc")
  ffi.C.free(q)
end

do
  local p = ffi.cast("int *", ffi.C.calloc(1, isz))
  H.eq(ffi.cast("void *", p) ~= nil, true, "calloc non-null")
  ffi.C.free(p)
end

print("ffi/523_ffi_calloc_realloc ok")
