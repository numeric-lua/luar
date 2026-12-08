-- jit/119_version_num.lua -- version string and numeric encoding consistency.
local H = dofile("tests/helpers.lua")

local major, minor, patch = tostring(luar.version):match("^(%d+)%.(%d+)%.(%d+)$")

do
  H.check(major ~= nil, "semver pattern")
end

do
  local expected = tonumber(major) * 10000 + tonumber(minor) * 100 + tonumber(patch)
  H.eq(luar.version_num, expected, "numeric encoding")
end

do
  H.eq(type(luar.version_num), "number", "version_num type")
  H.eq(math.type(luar.version_num), "integer", "version_num integer")
end

do
  H.check(tostring(luar.copyright):find("Luar", 1, true) ~= nil,
          "copyright name")
end

do
  H.check(tostring(luar.copyright):find(luar.version, 1, true) ~= nil,
          "copyright version")
end

print("jit/119_version_num ok")
