-- ffi/410_array_fill_lazy_step.lua -- lazy table sources with strides.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= 4 then return k * 10 end
    end,
  })
  local a = ffi.new("int[8]")
  ffi.array_fill(a, t, nil, 0, 0, 2)
  local want = {10, 0, 20, 0, 30, 0, 40, 0}
  for i = 0, 7 do H.eq(a[i], want[i + 1], "lazy dest step " .. i) end
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 1 and k <= 6 then return k end
    end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 3, 0, 0, 1, 2)
  H.eq(a[0], 1, "lazy src step first")
  H.eq(a[1], 3, "lazy src step second")
  H.eq(a[2], 5, "lazy src step third")
  H.eq(n, 3, "lazy src step lookups")
end

do
  local t = setmetatable({}, {
    __len = function () return 4 end,
    __index = function (_, k) return k end,
  })
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 2)
  H.eq(a[0], 1, "lazy len first")
  H.eq(a[1], 2, "lazy len second")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k <= 2 then return k end end,
  })
  local a = ffi.new("int[8]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(p, t, nil, 0, 0, 2) end,
           "count required for a pointer")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1 elseif k == 3 then return "bad" end
    end,
  })
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, t, 2, 0, 0, 2) end,
           "cannot convert")
  H.eq(a[0], 7, "lazy step atomic")
end

print("ffi/410_array_fill_lazy_step ok")
