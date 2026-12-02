-- ffi/412_array_fill_lazy_step_fuzz.lua -- randomized lazy sources with
-- destination/source strides.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x412)

for _ = 1, 800 do
  local n = math.random(1, 12)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local ds = math.random(-3, 3)
  if ds == 0 then ds = 1 end
  local ss = math.random(-3, 3)
  if ss == 0 then ss = 1 end
  local doff = math.random(0, n - 1)
  local soff = math.random(1, 10)
  local cap = (ds > 0) and ((n - 1 - doff) // ds + 1)
                    or (doff // (-ds) + 1)
  local cnt = math.random(0, cap)
  local t = setmetatable({}, {
    __index = function (_, k) return k end,
  })
  ffi.array_fill(a, t, cnt, doff, soff, ds, ss)
  for i = 0, n - 1 do
    local d = i - doff
    local hit, k
    if ds > 0 then
      hit = d >= 0 and d % ds == 0 and d // ds < cnt
      k = d // ds
    else
      hit = d <= 0 and (-d) % (-ds) == 0 and (-d) // (-ds) < cnt
      k = (-d) // (-ds)
    end
    local want = hit and (soff + k * ss + 1) or -1
    H.eq(a[i], want, "lazy fuzz " .. i)
  end
end

for _ = 1, 200 do
  local t = setmetatable({}, {
    __len = function () return 5 end,
    __index = function (_, k) return k * 2 end,
  })
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 3, 0, nil, 1, -2)
  H.eq(a[0], 10, "lazy len reverse first")
  H.eq(a[1], 6, "lazy len reverse second")
  H.eq(a[2], 2, "lazy len reverse third")
end

print("ffi/412_array_fill_lazy_step_fuzz ok")
