-- diff-ffi/c_symbols.lua -- ffi.C/ffi.load symbol identity, missing
-- symbols and recovery after a failed lookup.
local ffi = require("ffi")
local function b (v) return v and "true" or "false" end

ffi.cdef[[
int strlen(const char *);
int abs(int);
]]

-- Repeated lookups of the same function return the same cdata.
local s1 = ffi.C.strlen
local s2 = ffi.C.strlen
print(b(rawequal(s1, s2)))
print(b(s1 == s2))
print(type(s1))
print(s1("hello"))

-- Interleaved lookups keep each symbol's identity.
local a1 = ffi.C.abs
local s3 = ffi.C.strlen
local a2 = ffi.C.abs
print(b(rawequal(s1, s3)), b(rawequal(a1, a2)))
print(a1(-7), a2(-8))

-- Every ffi.load namespace resolves the same exported addresses.
local lib1 = ffi.load("c")
local lib2 = ffi.load("c", true)
print(b(rawequal(lib1, lib2)))
print(b(lib1 == lib2))
local ls1 = lib1.strlen
local ls2 = lib1.strlen
print(b(rawequal(ls1, ls2)))
print(b(ls1 == ls2))
print(b(ls1 == s1))
print(b(rawequal(ls1, s1)))
print(b(lib2.strlen == s1))
print(ls1("world"), lib2.strlen("abc"))

-- A failed lookup leaves the namespace usable and its cache intact.
local before = ffi.C.strlen
print(b(pcall(function () return ffi.C.no_such_symbol_in_libc end)))
print(b(pcall(function () return ffi.C.no_such_symbol_in_libc end)))
local after = ffi.C.strlen
print(b(rawequal(before, after)))
print(after("recovered"))
print(ffi.C.abs(-9))

-- A symbol declared but absent from the library also errors, and the
-- namespace recovers.
ffi.cdef[[
int luar_missing_symbol_probe(void);
]]
print(b(pcall(function () return ffi.C.luar_missing_symbol_probe end)))
print(b(pcall(function () return ffi.load("c").luar_missing_symbol_probe end)))
print(ffi.C.abs(-10), lib1.abs(-11))

-- Undeclared symbols error too, through both namespaces.
print(b(pcall(function () return ffi.C.luar_undeclared_symbol end)))
print(b(pcall(function () return lib1.luar_undeclared_symbol end)))
print(ffi.C.strlen("still"), lib1.strlen("usable"))

-- Function cdata identity survives a collection cycle.
collectgarbage("collect")
collectgarbage("collect")
print(b(rawequal(ffi.C.strlen, s1)))
