-- ffi/364_array_fill_lazy_len_presence.lua -- only an absent __len enables
-- destination-length inference for lazy tables.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () return 0 end,
    __index = function (_, k) return k end,
  })
  local a = ffi.new("int[2]", {9, 9})
  ffi.array_fill(a, t)
  H.eq(a[0], 9, "explicit zero len keeps first")
  H.eq(a[1], 9, "explicit zero len keeps second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= 2 then return k * 2 end
    end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t)
  H.eq(a[0], 2, "absent len fills first")
  H.eq(a[1], 4, "absent len fills second")
end

do
  local t = setmetatable({}, {
    __len = function () return 2 end,
    __index = function (_, k)
      if k >= 1 then return k * 3 end
    end,
  })
  local a = ffi.new("int[4]", {9, 9, 9, 9})
  ffi.array_fill(a, t)
  H.eq(a[0], 3, "len two first")
  H.eq(a[1], 6, "len two second")
  H.eq(a[2], 9, "len two tail")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k <= 2 then return k end end,
  })
  local p = ffi.cast("int *", 0)
  H.raises(function () ffi.array_fill(p, t) end, "count required")
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[1], 2, "pointer count fill")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 1 then return 1 end end,
  })
  local a = ffi.new("int[2]", {9, 9})
  H.raises(function () ffi.array_fill(a, t) end, "cannot convert nil")
  H.eq(a[0], 9, "lazy nil atomic first")
  H.eq(a[1], 9, "lazy nil atomic second")
end

print("ffi/364_array_fill_lazy_len_presence ok")
