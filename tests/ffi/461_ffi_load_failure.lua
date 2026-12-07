-- ffi/461_ffi_load_failure.lua -- failed library loads leave ffi usable.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef "int abs(int);"

do
  local ok, err = pcall(ffi.load, "libf461_missing.so")
  H.eq(ok, false, "missing library rejected")
  H.check(tostring(err):find("cannot load", 1, true) ~= nil,
          "missing library diagnostic")
end

do
  local lib = ffi.load(ffi.os == "OSX" and "libSystem.B.dylib" or "libc.so.6")
  H.eq(lib.abs(-3), 3, "library after failure")
end

do
  for i = 1, 10 do
    local ok = pcall(ffi.load, "libf461_missing_" .. i .. ".so")
    H.eq(ok, false, "repeat load failure " .. i)
    H.eq(ffi.C.abs(-4), 4, "ffi.C after load failure " .. i)
  end
end

do
  H.eq(ffi.C.abs(-5), 5, "global namespace")
end

do
  local ok = pcall(ffi.load, "")
  H.eq(ok, false, "empty library name rejected")
  H.eq(ffi.C.abs(-6), 6, "ffi.C after empty name")
end

print("ffi/461_ffi_load_failure ok")
