-- jit/117_identity.lua -- version identity across luar/jit/_VERSION.
local H = dofile("tests/helpers.lua")

do
  H.eq(_VERSION, "Lua 5.5", "_VERSION")
  H.eq(luar.lua_version, "Lua 5.5.1", "luar.lua_version")
end

do
  local suffix = tostring(jit.version):match("(%d+%.%d+%.%d+)$")
  H.eq(suffix, luar.version, "jit.version suffix")
end

do
  H.eq(type(luar.version_num), "number", "version_num type")
  H.check(luar.version_num >= 329, "version_num value")
end

do
  H.eq(luar.os, jit.os, "os identity")
end

do
  H.eq(luar.arch, jit.arch, "arch identity")
end

print("jit/117_identity ok")
