-- ffi/398_array_fill_dual_step_fuzz.lua -- randomized destination/source
-- strides in one fill.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x398)

local function hit (i, off, step)
  local d = i - off
  if step > 0 then
    return d >= 0 and d % step == 0, d // step
  end
  return d <= 0 and (-d) % (-step) == 0, (-d) // (-step)
end

for _ = 1, 800 do
  local n = math.random(1, 15)
  local m = math.random(1, 10)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local t = {}
  for i = 1, m do t[i] = math.random(-9, 9) end
  local ds = math.random(-3, 3)
  if ds == 0 then ds = 1 end
  local ss = math.random(-3, 3)
  if ss == 0 then ss = 1 end
  local doff = math.random(0, n - 1)
  local soff = math.random(0, m - 1)
  local dcnt = (ds > 0) and ((n - 1 - doff) // ds + 1)
                       or (doff // (-ds) + 1)
  local scnt = (ss > 0) and ((m - 1 - soff) // ss + 1)
                       or (soff // (-ss) + 1)
  local cnt = math.random(0, math.min(dcnt, scnt))
  ffi.array_fill(a, t, cnt, doff, soff, ds, ss)
  for i = 0, n - 1 do
    local ok, k = hit(i, doff, ds)
    local want = -1
    if ok and k < cnt then want = t[soff + k * ss + 1] end
    H.eq(a[i], want, "dual stride " .. i)
  end
end

for _ = 1, 200 do
  local a = ffi.new("int[8]", {7, 7, 7, 7, 7, 7, 7, 7})
  local t = {1, 0, "bad", 0, 3}
  H.raises(function () ffi.array_fill(a, t, 2, 0, 0, 2, 2) end,
           "cannot convert")
  H.eq(a[0], 7, "dual stride atomic")
end

print("ffi/398_array_fill_dual_step_fuzz ok")
