-- jit/118_features.lua -- luar.features agrees with the actual build.
local H = dofile("tests/helpers.lua")

do
  H.eq(type(luar.features), "table", "features table")
end

do
  H.eq(type(luar.features.jit), "boolean", "jit flag type")
  H.eq(luar.features.jit, jit.status() == true, "jit flag matches status")
end

do
  local ok = pcall(require, "ffi")
  H.eq(type(luar.features.ffi), "boolean", "ffi flag type")
  H.eq(luar.features.ffi, ok, "ffi flag matches build")
end

do
  H.eq(luar.features.table, true, "table extension")
end

do
  for k, v in pairs(luar.features) do
    H.eq(type(v), "boolean", "feature boolean " .. k)
  end
end

print("jit/118_features ok")
