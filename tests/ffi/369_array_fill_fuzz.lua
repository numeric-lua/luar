-- ffi/369_array_fill_fuzz.lua -- deterministic randomized array_fill checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x369)

local function check_array (a, n, off, cnt, want)
  for i = 0, n - 1 do
    local expected = -1
    if i >= off and i < off + cnt then expected = want(i - off) end
    if a[i] ~= expected then
      H.eq(a[i], expected, "fill value at " .. i)
    end
  end
end

for _ = 1, 500 do
  local n = math.random(0, 12)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local off = math.random(0, n)
  local cnt = math.random(0, n - off)
  local v = math.random(-20, 20)
  ffi.array_fill(a, v, cnt, off)
  check_array(a, n, off, cnt, function () return v end)
end

for _ = 1, 500 do
  local n = math.random(0, 12)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local m = math.random(0, 8)
  local t = {}
  for i = 1, m do t[i] = math.random(-20, 20) end
  local off = math.random(0, n)
  local soff = math.random(0, m)
  local cnt = math.random(0, math.min(n - off, m - soff))
  ffi.array_fill(a, t, cnt, off, soff)
  check_array(a, n, off, cnt, function (k)
    local idx = soff + k + 1
    return idx <= m and t[idx] or 0
  end)
end

for _ = 1, 300 do
  local n = math.random(1, 12)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local off = math.random(0, n)
  local m = n - off
  local t = setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= m then return k * 2 end
    end,
  })
  ffi.array_fill(a, t, nil, off)
  check_array(a, n, off, m, function (k) return (k + 1) * 2 end)
end

for _ = 1, 200 do
  local n = math.random(0, 8)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local off = math.random(0, n)
  local cnt = math.random(0, n - off)
  local t = setmetatable({}, {
    __index = function (_, k)
      if k >= 1 and k <= cnt then return 9 end
    end,
  })
  ffi.array_fill(a, t, cnt, off)
  check_array(a, n, off, cnt, function () return 9 end)
end

for _ = 1, 200 do
  local n = math.random(2, 8)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local t = setmetatable({}, {
    __index = function (_, k)
      if k == 1 then return 1 end
    end,
  })
  H.raises(function () ffi.array_fill(a, t) end, "cannot convert nil")
  for i = 0, n - 1 do H.eq(a[i], -1, "atomic tail " .. i) end
end

print("ffi/369_array_fill_fuzz ok")
