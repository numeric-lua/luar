-- ffi/367_init_base0_single.lua -- key 0 detection is not read twice.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local function counted (limit)
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 0 and k <= limit then return k end
    end,
  })
  return t, function () return n end
end

do
  local t, calls = counted(1)
  local a = ffi.new("int[2]", t)
  H.eq(a[0], 0, "base0 first")
  H.eq(a[1], 1, "base0 second")
  -- key 0 once, key 1, and key 2 to stop.
  H.eq(calls(), 3, "base0 key0 not doubled")
end

do
  local n = 0
  local t = setmetatable({}, {
    __index = function (_, k)
      n = n + 1
      if k >= 1 and k <= 2 then return k end
    end,
  })
  local a = ffi.new("int[2]", t)
  H.eq(a[0], 1, "base1 first")
  H.eq(a[1], 2, "base1 second")
  -- key 0, keys 1..2, key 3 to stop.
  H.eq(n, 4, "base1 lookups")
end

do
  local t = setmetatable({}, {
    __index = function (_, k) if k == 0 then return 0 end end,
  })
  H.raises(function () ffi.new("int[0]", t) end, "initializer too long")
end

do
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 0 then return {5, 6} elseif k == 1 then return {7, 8} end
    end,
  })
  local a = ffi.new("int[2][2]", t)
  H.eq(a[0][0], 5, "nested base0 first")
  H.eq(a[1][1], 8, "nested base0 last")
end

print("ffi/367_init_base0_single ok")
