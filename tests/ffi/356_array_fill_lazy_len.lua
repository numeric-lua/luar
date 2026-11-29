-- ffi/356_array_fill_lazy_len.lua -- explicit count avoids __len for lazy
-- __index tables.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () error("len called") end,
    __index = function (_, k)
      if k >= 1 and k <= 2 then return k end
    end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[0], 1, "lazy count skips __len first")
  H.eq(a[1], 2, "lazy count skips __len second")
end

do
  local t = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k)
      if k >= 1 and k <= 2 then return k * 3 end
    end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t)
  H.eq(a[0], 3, "lazy default uses __len first")
  H.eq(a[1], 6, "lazy default uses __len second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= 3 then return k * 4 end
    end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2, 0, 1)
  H.eq(a[0], 8, "lazy offset first")
  H.eq(a[1], 12, "lazy offset second")
end

do
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, {1}, 2) end,
           "source range exceeds table")
  H.eq(a[0], 9, "plain short first")
  H.eq(a[1], 9, "plain short second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1 end
    end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, t, 2) end, "cannot convert nil")
  H.eq(a[0], 9, "lazy nil atomic first")
  H.eq(a[1], 9, "lazy nil atomic second")
end

print("ffi/356_array_fill_lazy_len ok")
