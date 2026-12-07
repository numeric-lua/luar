-- ffi/505_ffi_metatype_tostring.lua -- __tostring return validation.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local function ctype (name, ret)
  return ffi.metatype("struct " .. name .. " { int x; }",
                      {__tostring = function () return ret end})
end

do
  local ct = ctype("F505Str", "ok505")
  H.eq(tostring(ct()), "ok505", "string return")
end

do
  local ct = ctype("F505Nil", nil)
  H.raises(function () return tostring(ct()) end, "must return a string")
end

do
  local ct = ctype("F505Num", 5)
  H.eq(tostring(ct()), "5", "number return")
end

do
  local ct = ctype("F505Tbl", {})
  H.raises(function () return tostring(ct()) end, "must return a string")
end

do
  local ct = ctype("F505Ok2", "again")
  H.eq(tostring(ct()), "again", "recovery")
end

print("ffi/505_ffi_metatype_tostring ok")
