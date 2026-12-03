-- diff-ffi/load_edges.lua -- library loading and missing symbols.
local ffi = require("ffi")

local missing = pcall(function ()
  return ffi.load("no-such-library-for-diff-tests")
end)
print(missing and "loaded" or "error")

local libc = ffi.load("c")
print(type(libc.strlen) == "cdata" and "symbol" or "missing")
print(pcall(function () return libc.no_such_symbol_here end) and
  "found" or "error")
print(pcall(function () return ffi.C.no_such_symbol_here end) and
  "found" or "error")
print(pcall(function () return ffi.C.abs(1, 2) end) and "called" or "error")
