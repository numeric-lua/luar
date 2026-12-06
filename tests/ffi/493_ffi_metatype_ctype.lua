-- ffi/493_ffi_metatype_ctype.lua -- the ctype returned by ffi.metatype.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local ct = ffi.metatype("struct F493Item { int x; }",
                        {__new = function (t, x)
                           local v = ffi.new(t)
                           v.x = x
                           return v
                         end})

do
  H.eq(type(ct), "cdata", "metatype returns cdata")
  H.eq(ffi.sizeof(ct), ffi.sizeof("struct F493Item"), "metatype size")
end

do
  local v = ct(4)
  H.eq(ffi.istype(ct, v), true, "istype metatype value")
  H.eq(ffi.istype("struct F493Item", v), true, "istype original name")
end

do
  local v = ct(6)
  H.eq(v.x, 6, "__new through ctype")
end

do
  local v = ffi.new(ct)
  H.eq(v.x, 0, "ffi.new with metatype ctype")
end

do
  local v = ffi.new("struct F493Item")
  H.eq(ffi.istype(ct, v), true, "ctype matches plain struct")
end

print("ffi/493_ffi_metatype_ctype ok")
