-- ffi/451_ffi_call_null_pointer.lua -- nil/ffi.NULL conversions, including
-- the heap argument-array path.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_isnull (const char *);
int helper_isnull9 (const char *, int, int, int, int, int, int, int, int);
]]

do
  H.eq(lib.helper_isnull(nil), 1, "nil pointer")
end

do
  H.eq(lib.helper_isnull("x"), 0, "non-null string")
end

do
  H.eq(lib.helper_isnull(ffi.NULL), 1, "ffi.NULL")
end

do
  H.eq(lib.helper_isnull9(nil, 1, 1, 1, 1, 1, 1, 1, 1), 9,
       "nil pointer heap")
  H.eq(lib.helper_isnull9(ffi.NULL, 1, 1, 1, 1, 1, 1, 1, 1), 9,
       "ffi.NULL heap")
end

do
  H.eq(lib.helper_isnull9("x", 1, 1, 1, 1, 1, 1, 1, 1), 8,
       "string pointer heap")
  H.eq(lib.helper_isnull9(ffi.cast("const char *", "y"),
                          1, 1, 1, 1, 1, 1, 1, 1), 8,
       "cdata pointer heap")
end

print("ffi/451_ffi_call_null_pointer ok")
