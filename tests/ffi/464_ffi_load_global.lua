-- tests/ffi/464_ffi_load_global.lua -- ffi.load global flag and namespaces.
local ok, ffi = pcall(require, "ffi")
if not ok then print("ffi/464_ffi_load_global: skipped (FFI unavailable)") return end
local H = dofile("tests/helpers.lua")

ffi.cdef[[
int strlen(const char *);
int abs(int);
]]

local gloaded = ffi.load("c", true)
local scoped = ffi.load("c", false)

H.eq(type(gloaded), "userdata")
H.eq(type(gloaded.strlen), "cdata")
H.eq(gloaded.strlen("hello"), 5)
H.eq(scoped.strlen("hello"), 5)
H.eq(ffi.C.strlen("hello"), 5)
H.eq(gloaded.abs(-7), 7)
H.eq(scoped.abs(-8), 8)
H.check(gloaded ~= scoped, "each ffi.load returns its own namespace")
H.check(gloaded ~= ffi.load("c", true), "repeat loads are distinct objects")
H.check(gloaded ~= ffi.C, "a loaded namespace is not ffi.C")
H.raises(function () return ffi.load("no-such-library-464", true) end)
H.raises(function () return ffi.load("no-such-library-464", false) end)
H.raises(function () return ffi.load(464) end)
print("ffi/464_ffi_load_global ok")
