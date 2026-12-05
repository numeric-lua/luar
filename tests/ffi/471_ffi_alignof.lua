-- ffi/471_ffi_alignof.lua -- alignment of scalar and aggregate types.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F471Mixed { char c; double d; };
struct F471Chars { char a; char b; };
]]

do H.eq(ffi.alignof("char"), 1, "char alignment") end
do H.eq(ffi.alignof("int"), 4, "int alignment") end
do H.eq(ffi.alignof("double"), 8, "double alignment") end
do H.eq(ffi.alignof("void *"), ffi.sizeof("void *"), "pointer alignment") end

do
  H.eq(ffi.alignof("struct F471Mixed"), 8, "mixed struct alignment")
  H.eq(ffi.alignof("struct F471Chars"), 1, "char struct alignment")
end

print("ffi/471_ffi_alignof ok")
