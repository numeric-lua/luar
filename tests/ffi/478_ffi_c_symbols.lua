-- tests/ffi/478_ffi_c_symbols.lua -- ffi.C/ffi.load symbol behavior:
-- repeated lookups, cdata identity, missing symbols (undeclared and
-- declared-but-absent) and recovery after a failed lookup.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int strlen(const char *);
int abs(int);
int atoi(const char *);
int getpid(void);
int rand(void);
int luar_missing_symbol_probe(void);
]]

H.eq(type(ffi.C), "userdata", "ffi.C is a namespace")
H.check(rawequal(ffi.C, ffi.C), "ffi.C is stable")

local s1 = ffi.C.strlen
local s2 = ffi.C.strlen
H.check(rawequal(s1, s2), "repeated ffi.C lookup returns the same cdata")
H.check(s1 == s2, "repeated ffi.C lookup compares equal")
H.eq(type(s1), "cdata", "function symbol is cdata")
H.eq(s1("hello"), 5, "function symbol calls")
H.eq(ffi.C.abs(-7), 7, "call through ffi.C")

-- Interleaved lookups and enough distinct symbols to evict the small
-- direct-mapped cache must not change any symbol's identity.
local a1 = ffi.C.abs
local names = {"atoi", "getpid", "rand"}
for i = 1, #names do
  H.eq(type(ffi.C[names[i]]), "cdata", names[i] .. " lookup")
end
H.check(rawequal(ffi.C.strlen, s1), "identity after other lookups")
H.check(rawequal(ffi.C.abs, a1), "interleaved identity")

-- ffi.load namespaces resolve the same exported addresses but are
-- distinct namespace objects with distinct cdata wrappers.
local lib1 = ffi.load("c")
local lib2 = ffi.load("c")
local libg = ffi.load("c", true)
H.check(not rawequal(lib1, lib2), "ffi.load returns a fresh namespace")
H.check(lib1 ~= lib2, "namespaces do not compare equal")
H.eq(lib1.strlen("world"), 5, "ffi.load symbol calls")
local l1 = lib1.strlen
H.check(rawequal(l1, lib1.strlen), "repeated ffi.load lookup identity")
H.check(l1 == lib1.strlen, "same address on repeated ffi.load lookup")
H.check(l1 == lib2.strlen, "same address across ffi.load namespaces")
H.check(not rawequal(l1, lib2.strlen), "different cdata objects across namespaces")
H.check(libg.strlen == lib1.strlen, "global ffi.load resolves the same address")

-- Missing symbols: undeclared names are rejected before the lookup,
-- declared-but-absent ones fail at dlsym.
H.raises(function () return ffi.C.luar_undeclared_probe end,
         "missing declaration", "undeclared ffi.C symbol")
H.raises(function () return lib1.luar_undeclared_probe end,
         "missing declaration", "undeclared ffi.load symbol")
H.raises(function () return ffi.C.luar_missing_symbol_probe end,
         "cannot resolve symbol", "declared but absent ffi.C symbol")
H.raises(function () return lib1.luar_missing_symbol_probe end,
         "cannot resolve symbol", "declared but absent ffi.load symbol")

-- A failed lookup must not poison the namespace or its cached cdata.
local before = ffi.C.strlen
H.raises(function () return ffi.C.luar_missing_symbol_probe end,
         "cannot resolve symbol", "second failed lookup")
H.check(rawequal(ffi.C.strlen, before), "cache survives a failed lookup")
H.eq(ffi.C.strlen("recovered"), 9, "ffi.C recovers after a failed lookup")
H.eq(lib1.abs(-12), 12, "ffi.load recovers after a failed lookup")
H.eq(ffi.C.abs(-13), 13, "ffi.C recovers after an undeclared lookup")

-- Function cdata keeps its namespace (and therefore the dlopen handle)
-- alive after the local namespace reference is gone.
local kept
do
  local lib = ffi.load("c")
  kept = lib.abs
end
collectgarbage("collect")
collectgarbage("collect")
H.eq(kept(-14), 14, "function cdata keeps its library loaded")
H.check(rawequal(ffi.C.strlen, s1), "identity survives GC")
print("ffi/478_ffi_c_symbols ok")
