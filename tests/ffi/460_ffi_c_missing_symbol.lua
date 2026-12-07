-- ffi/460_ffi_c_missing_symbol.lua -- failed symbol lookup leaves the
-- namespace usable.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int abs(int);"

do
  local ok, err = pcall(function () return ffi.C.f460_missing end)
  H.eq(ok, false, "missing symbol rejected")
  H.check(tostring(err):find("missing declaration", 1, true) ~= nil,
          "missing symbol diagnostic")
end

do
  H.eq(ffi.C.abs(-3), 3, "valid symbol after failure")
end

do
  for i = 1, 20 do
    local ok = pcall(function () return ffi.C["f460_missing_" .. i] end)
    H.eq(ok, false, "repeat missing " .. i)
    H.eq(ffi.C.abs(-4), 4, "valid after repeat " .. i)
  end
end

do
  local lib = ffi.load(ffi.os == "OSX" and "libSystem.B.dylib" or "libc.so.6")
  H.eq(lib.abs(-5), 5, "namespace symbol")
  H.eq(ffi.C.abs(-6), 6, "global namespace unaffected")
end

do
  local f = ffi.cast("int (*)(int)", ffi.C.abs)
  H.eq(f(-7), 7, "function pointer after failures")
end

print("ffi/460_ffi_c_missing_symbol ok")
