-- ffi/458_cdef_recovery.lua -- later declarations remain usable after a
-- rejected one.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int abs(int);"

do
  H.raises(function () ffi.cdef "void bad458a (__int128 x);" end,
           "__int128")
  H.eq(ffi.C.abs(-3), 3, "callable after __int128 error")
end

do
  H.raises(function () ffi.cdef "long double bad458b (void);" end,
           "long double")
  H.eq(ffi.C.abs(-4), 4, "callable after long double error")
end

do
  H.raises(function () ffi.cdef "struct F458a { __int128 x; };" end,
           "__int128")
  ffi.cdef "struct F458b { int x; };"
  H.eq(ffi.sizeof("struct F458b"), 4, "valid struct after error")
end

do
  ffi.cdef "typedef int f458_int;"
  H.eq(ffi.sizeof("f458_int"), ffi.sizeof("int"), "typedef after errors")
end

do
  for i = 1, 20 do
    local ok = pcall(ffi.cdef, "void bad458c" .. i .. " (_Atomic int);")
    H.eq(ok, false, "repeated cdef error " .. i)
    H.eq(ffi.C.abs(-5), 5, "callable after repeat " .. i)
  end
end

print("ffi/458_cdef_recovery ok")
