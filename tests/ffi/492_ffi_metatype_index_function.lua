-- ffi/492_ffi_metatype_index_function.lua -- function-valued __index.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local calls = 0
local mt = {
  __index = function (self, key)
    calls = calls + 1
    if key == "double" then return self.x * 2 end
    if key == "label" then return "item" end
    return nil
  end,
}
local ct = ffi.metatype("struct F492Item { int x; }", mt)

do
  local v = ct(5)
  H.eq(v.double, 10, "__index function computes")
  H.eq(calls, 1, "__index called once")
end

do
  local v = ct(5)
  H.eq(v.x, 5, "field access bypasses __index")
  H.eq(calls, 1, "field does not call __index")
end

do
  local v = ct(3)
  H.eq(v.label, "item", "__index string")
end

do
  local v = ct(3)
  H.eq(v.missing, nil, "__index missing nil")
end

do
  local v = ct(4)
  v.x = 7
  H.eq(v.x, 7, "field write")
  H.eq(v.double, 14, "computed after write")
end

print("ffi/492_ffi_metatype_index_function ok")
