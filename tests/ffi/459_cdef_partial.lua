-- ffi/459_cdef_partial.lua -- declarations before a later error in the
-- same cdef chunk remain installed.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local ok = pcall(ffi.cdef,
    "struct F459a { int x; }; void bad459a (long double);")
  H.eq(ok, false, "chunk rejected")
  H.eq(ffi.sizeof("struct F459a"), 4, "earlier struct remains")
end

do
  local ok = pcall(ffi.cdef,
    "typedef int f459_int; void bad459b (__int128);")
  H.eq(ok, false, "typedef chunk rejected")
  H.eq(ffi.sizeof("f459_int"), ffi.sizeof("int"), "earlier typedef remains")
end

do
  local ok = pcall(ffi.cdef,
    "int abs(int); void bad459c (_Atomic int);")
  H.eq(ok, false, "function chunk rejected")
  H.eq(ffi.C.abs(-9), 9, "earlier function remains callable")
end

do
  ffi.cdef "struct F459b { int y; };"
  H.eq(ffi.sizeof("struct F459b"), 4, "later chunk works")
end

do
  for i = 1, 20 do
    local ok = pcall(ffi.cdef,
      "struct F459r" .. i .. " { int z; }; void bad459r (__int128);")
    H.eq(ok, false, "repeat chunk rejected " .. i)
    H.eq(ffi.sizeof("struct F459r" .. i), 4, "repeat struct remains " .. i)
  end
end

print("ffi/459_cdef_partial ok")
