-- ffi/494_ffi_metatype_new.lua -- __new invocation and return values.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local seen
local ct = ffi.metatype("struct F494Item { int x; }",
                        {__new = function (t)
                           seen = t
                           local v = ffi.new(t)
                           v.x = 4
                           return v
                         end})

do
  local v = ct()
  H.eq(seen, ct, "__new receives ctype")
  H.eq(v.x, 4, "__new result")
  H.eq(ffi.istype(ct, v), true, "__new cdata type")
end

do
  local v = ffi.new(ct)
  H.eq(seen, ct, "ffi.new does not call __new")
  H.eq(v.x, 0, "ffi.new zero init")
end

do
  local tct = ffi.metatype("struct F494Table { int x; }",
                           {__new = function () return {x = 9} end})
  local v = tct()
  H.eq(type(v), "table", "__new table return")
  H.eq(v.x, 9, "__new table value")
end

do
  local oct = ffi.metatype("struct F494Other { int y; }",
                           {__new = function () return ffi.new("struct F494Other", {y = 6}) end})
  local v = oct()
  H.eq(ffi.istype("struct F494Other", v), true, "__new other cdata")
  H.eq(v.y, 6, "__new other value")
end

do
  local v = ct()
  H.eq(v.x, 4, "repeated __new")
end

print("ffi/494_ffi_metatype_new ok")
