-- ffi/430_array_fill_metatable_len_single.lua -- __len is authoritative in
-- the one-element table fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () return 0 end,
    __index = function () return 9 end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 0, 0, 2) end,
           "source range exceeds table")
  H.eq(a[0], 7, "__len zero atomic")
end

do
  local t = setmetatable({}, {
    __len = function () return 1 end,
    __index = function (_, k) if k == 1 then return 5 end end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 1, 1, 0, 2)
  H.eq(a[1], 5, "__len one value")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 1 then return 4 end end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 1, 0, 0, 2)
  H.eq(a[0], 4, "lazy no len value")
end

do
  local t = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k) return k end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 1, 2, 1, 2)
  H.eq(a[2], 2, "__len two offset")
  local b = ffi.new("int[3]")
  H.raises(function () ffi.array_fill(b, t, 1, 2, 2, 2) end,
           "source range exceeds table")
end

do
  local t = setmetatable({}, {__len = function () return 0 end})
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 1, 0, 2) end,
           "source range exceeds table")
  H.eq(a[1], 7, "len zero tail atomic")
end

print("ffi/430_array_fill_metatable_len_single ok")
