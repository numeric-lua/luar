-- ffi/435_array_fill_table_len_default.lua -- default counts for table
-- sources with __len in strided fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () return 1 end,
    __index = function (_, k) if k == 1 then return 7 end end,
  })
  local a = ffi.new("int[4]")
  ffi.array_fill(a, t, nil, 0, 0, 2)
  H.eq(a[0], 7, "__len one default")
end

do
  local t = setmetatable({}, {
    __len = function () return 0 end,
    __index = function () return 7 end,
  })
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, t, nil, 0, 0, 2)
  H.eq(a[0], 9, "__len zero default no-op")
end

do
  local t = {5}
  local a = ffi.new("int[4]")
  ffi.array_fill(a, t, nil, 1, 0, 2)
  H.eq(a[1], 5, "plain len default")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k <= 2 then return k * 3 end end,
  })
  local a = ffi.new("int[4]")
  ffi.array_fill(a, t, nil, 0, 0, 3)
  H.eq(a[0], 3, "lazy default first")
  H.eq(a[3], 6, "lazy default second")
end

do
  local t = setmetatable({}, {
    __len = function () return 1 end,
    __index = function (_, k) if k == 1 then return 4 end end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, nil, 1, 0, -2)
  H.eq(a[1], 4, "reverse __len default")
end

print("ffi/435_array_fill_table_len_default ok")
