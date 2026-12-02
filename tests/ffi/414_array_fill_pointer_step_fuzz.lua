-- ffi/414_array_fill_pointer_step_fuzz.lua -- randomized strided pointer fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x414)

for _ = 1, 500 do
  local n = math.random(1, 12)
  local m = math.random(1, 12)
  local src = ffi.new("int[?]", m)
  for i = 0, m - 1 do src[i] = i end
  local p = ffi.cast("int *", src)
  local dst = ffi.new("int[?]", n)
  for i = 0, n - 1 do dst[i] = -1 end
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
  ffi.array_fill(dst, p, cnt, doff, soff, ds, ss)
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
    local want = hit and src[soff + k * ss] or -1
    H.eq(dst[i], want, "pointer fuzz " .. i)
  end
end

for _ = 1, 100 do
  local src = ffi.new("int[2]", {1, 2})
  local p = ffi.cast("int *", src)
  local dst = ffi.new("int[3]")
  H.raises(function () ffi.array_fill(dst, p, 2, 2, 0, 2, 1) end,
           "range exceeds array")
  H.eq(dst[0], 0, "pointer fuzz atomic")
end

print("ffi/414_array_fill_pointer_step_fuzz ok")
