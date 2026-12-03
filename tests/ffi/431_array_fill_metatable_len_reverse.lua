-- ffi/431_array_fill_metatable_len_reverse.lua -- __len checks in the
-- one-element metatable fast path with reverse destinations.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () return 0 end,
    __index = function () return 9 end,
  })
  local a = ffi.new("int[3]", {7, 7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 2, 0, -2) end,
           "source range exceeds table")
  H.eq(a[2], 7, "reverse len zero atomic")
end

do
  local t = setmetatable({}, {
    __len = function () return 1 end,
    __index = function (_, k) if k == 1 then return 5 end end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 1, 2, 0, -2)
  H.eq(a[2], 5, "reverse len one target")
end

do
  local t = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k) return k * 10 end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 1, 1, 1, -2)
  H.eq(a[1], 20, "reverse len two offset")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 3 then return 4 end end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 1, 0, 2, -2)
  H.eq(a[0], 4, "reverse lazy no len")
end

do
  local t = setmetatable({}, {
    __len = function () return -1 end,
    __index = function () return 1 end,
  })
  H.raises(function () ffi.array_fill(ffi.new("int[2]"), t, 1, 0, 0, -2) end,
           "invalid table length")
end

print("ffi/431_array_fill_metatable_len_reverse ok")
