-- ffi/456_cdef_long_double.lua -- unsupported long double diagnostics.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function rejects (decl)
  local ok, err = pcall(ffi.cdef, decl)
  H.eq(ok, false, "long double rejected")
  H.check(tostring(err):find("long double", 1, true) ~= nil,
          "long double named in error")
end

do
  rejects("void f456a (long double x);")
end

do
  rejects("long double f456b (void);")
end

do
  rejects("typedef long double f456_ld;")
end

do
  rejects("struct F456S { long double x; };")
end

do
  rejects("extern long double f456c;")
end

print("ffi/456_cdef_long_double ok")
