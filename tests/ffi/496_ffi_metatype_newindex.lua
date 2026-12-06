-- ffi/496_ffi_metatype_newindex.lua -- __newindex fallback for unknown keys.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local writes = {}
local ct = ffi.metatype("struct F496Item { int x; }",
                        {__newindex = function (self, key, value)
                           writes[key] = value
                         end})

do
  local v = ct()
  v.extra = 3
  H.eq(writes.extra, 3, "__newindex captures unknown key")
  H.eq(v.x, 0, "field unchanged by fallback")
end

do
  local v = ct()
  v.x = 7
  H.eq(v.x, 7, "field write bypasses __newindex")
  H.eq(writes.x, nil, "__newindex not called for field")
end

do
  local plain = ffi.metatype("struct F496Plain { int y; }", {})
  local v = plain()
  H.raises(function () v.extra = 1 end, "no member named")
end

do
  local v = ct()
  v.a, v.b = 1, 2
  H.eq(writes.a, 1, "first unknown key")
  H.eq(writes.b, 2, "second unknown key")
end

do
  local v = ct()
  v.extra = 9
  H.eq(writes.extra, 9, "fallback after other writes")
end

print("ffi/496_ffi_metatype_newindex ok")
