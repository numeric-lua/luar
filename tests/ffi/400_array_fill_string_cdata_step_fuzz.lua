-- ffi/400_array_fill_string_cdata_step_fuzz.lua -- dual strides with
-- string and cdata sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x400)

local function hit (i, off, step)
  local d = i - off
  if step > 0 then
    return d >= 0 and d % step == 0, d // step
  end
  return d <= 0 and (-d) % (-step) == 0, (-d) // (-step)
end

for _ = 1, 500 do
  local n = math.random(1, 12)
  local m = math.random(1, 10)
  local a = ffi.new("char[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local s = string.rep("x", m)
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
  ffi.array_fill(a, s, cnt, doff, soff, ds, ss)
  for i = 0, n - 1 do
    local ok, k = hit(i, doff, ds)
    local want = -1
    if ok and k < cnt then want = string.byte(s, soff + k * ss + 1) end
    H.eq(a[i], want, "string dual " .. i)
  end
end

for _ = 1, 500 do
  local n = math.random(1, 12)
  local m = math.random(1, 10)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local src = ffi.new("int[?]", m)
  for i = 0, m - 1 do src[i] = i * 3 - 7 end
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
  ffi.array_fill(a, src, cnt, doff, soff, ds, ss)
  for i = 0, n - 1 do
    local ok, k = hit(i, doff, ds)
    local want = -1
    if ok and k < cnt then want = src[soff + k * ss] end
    H.eq(a[i], want, "cdata dual " .. i)
  end
end

for _ = 1, 100 do
  local a = ffi.new("int[8]", {7, 7, 7, 7, 7, 7, 7, 7})
  local src = ffi.new("int[2]", {1, 2})
  H.raises(function () ffi.array_fill(a, src, 3, 0, 0, 2, 2) end,
           "source range exceeds array")
  H.eq(a[0], 7, "cdata dual atomic")
  H.raises(function () ffi.array_fill(a, "ab", 3, 0, 0, 2, 2) end,
           "source range exceeds string")
end

print("ffi/400_array_fill_string_cdata_step_fuzz ok")
