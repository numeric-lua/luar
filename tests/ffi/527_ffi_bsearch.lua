-- ffi/527_ffi_bsearch.lua -- bsearch with a Lua comparator.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void *bsearch (const void *, const void *, size_t, size_t,
               int (*)(const void *, const void *));
]]

local cmp = ffi.cast("int (*)(const void *, const void *)", function (x, y)
  local a = ffi.cast("const int *", x)[0]
  local b = ffi.cast("const int *", y)[0]
  if a < b then return -1 end
  if a > b then return 1 end
  return 0
end)

local data = ffi.new("int[4]", {1, 2, 3, 4})
local function find (v)
  local key = ffi.new("int[1]", {v})
  local p = ffi.C.bsearch(key, data, 4, ffi.sizeof("int"), cmp)
  if p == nil then return nil end
  return ffi.cast("int *", p)[0]
end

do H.eq(find(3), 3, "find middle") end
do H.eq(find(1), 1, "find first") end
do H.eq(find(4), 4, "find last") end
do H.eq(find(9), nil, "missing value") end

do
  local key = ffi.new("int[1]", {1})
  local p = ffi.C.bsearch(key, data, 0, ffi.sizeof("int"), cmp)
  H.eq(p, nil, "empty range")
end

print("ffi/527_ffi_bsearch ok")
