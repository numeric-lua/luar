-- diff-ffi/load_global.lua -- ffi.load global flag and namespaces.
local ffi = require("ffi")
ffi.cdef[[
int strlen(const char *);
int abs(int);
]]

local gloaded = ffi.load("c", true)
local scoped = ffi.load("c", false)

print(type(gloaded), type(gloaded.strlen))
print(gloaded.strlen("hello"), scoped.strlen("hello"), ffi.C.strlen("world"))
print(tostring(gloaded == scoped))
print(tostring(gloaded == ffi.C), tostring(gloaded == ffi.load("c", true)))
print(gloaded.abs(-7), scoped.abs(-8))
print(pcall(function ()
  return ffi.load("no-such-library-for-diff-tests", true)
end) and "loaded" or "error")
print(pcall(function ()
  return ffi.load("no-such-library-for-diff-tests", false)
end) and "loaded" or "error")
print(type(ffi.load("c").strlen))
