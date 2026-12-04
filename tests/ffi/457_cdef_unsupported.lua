-- ffi/457_cdef_unsupported.lua -- unsupported C constructs are rejected
-- with the construct named.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local function rejects (decl, token)
  local ok, err = pcall(ffi.cdef, decl)
  H.eq(ok, false, decl .. " rejected")
  H.check(tostring(err):find(token, 1, true) ~= nil,
          token .. " named in error")
end

do rejects("void f457a (__int128 x);", "__int128") end
do rejects("void f457b (_Complex double x);", "_Complex") end
do rejects("void f457c (_Atomic int x);", "_Atomic") end
do rejects("void f457d (long double x[2]);", "long double") end
do rejects("struct F457 { __int128 x; };", "__int128") end

print("ffi/457_cdef_unsupported ok")
