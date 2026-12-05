-- ffi/469_ffi_array_variable_shape.lua -- exported array references expose
-- length, size and indexing.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()

ffi.cdef[[
extern int helper_array[3];
int helper_array_get (int);
void helper_array_set (int, int);
]]

lib.helper_array_set(0, 1)
lib.helper_array_set(1, 2)
lib.helper_array_set(2, 3)

do
  local a = lib.helper_array
  H.eq(ffi.sizeof(a), 3 * ffi.sizeof("int"), "array size")
  H.check(ffi.istype("int[3]", a), "array type")
end

do
  local a = lib.helper_array
  H.eq(a[0], 1, "array first")
  H.eq(a[2], 3, "array last")
end

do
  lib.helper_array[1] = 21
  H.eq(lib.helper_array_get(1), 21, "array element write")
  H.eq(lib.helper_array[1], 21, "array element read")
end

do
  local a = lib.helper_array
  local p = ffi.cast("int *", a)
  H.eq(p[1], 21, "array decays to pointer")
  p[1] = 22
  H.eq(lib.helper_array[1], 22, "pointer write back")
end

do
  for i = 0, 2 do
    lib.helper_array[i] = i + 7
    H.eq(lib.helper_array[i], i + 7, "array repeat " .. i)
  end
end

print("ffi/469_ffi_array_variable_shape ok")
