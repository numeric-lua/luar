-- ffi/391_array_fill_step_fuzz.lua -- deterministic strided fill checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x391)

for _ = 1, 300 do
  local n = math.random(1, 16)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local step = math.random(-3, 3)
  if step == 0 then step = 1 end
  local off
  if step > 0 then off = math.random(0, n - 1)
  else off = math.random(0, n - 1) end
  local cap = (step > 0) and ((n - 1 - off) // step + 1)
                        or (off // (-step) + 1)
  local cnt = math.random(0, cap)
  local v = math.random(-20, 20)
  ffi.array_fill(a, v, cnt, off, 0, step)
  for i = 0, n - 1 do
    local want = -1
    if cnt > 0 and (i - off) % step == 0 then
      local k = (i - off) // step
      if k >= 0 and k < cnt then want = v end
    end
    H.eq(a[i], want, "scalar strided " .. i)
  end
end

for _ = 1, 300 do
  local n = math.random(1, 16)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local m = math.random(1, 8)
  local t = {}
  for i = 1, m do t[i] = math.random(-20, 20) end
  local step = math.random(1, 3)
  local off = math.random(0, n - 1)
  local cap = (n - 1 - off) // step + 1
  local cnt = math.random(0, math.min(cap, m))
  ffi.array_fill(a, t, cnt, off, 0, step)
  for i = 0, n - 1 do
    local want = -1
    local d = i - off
    if d >= 0 and d % step == 0 then
      local k = d // step
      if k < cnt then want = t[k + 1] end
    end
    H.eq(a[i], want, "table strided " .. i)
  end
end

for _ = 1, 200 do
  local n = math.random(2, 16)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = -1 end
  local off = math.random(0, n - 1)
  local step = math.random(-3, 3)
  if step == 0 then step = 1 end
  local cap = (step > 0) and ((n - 1 - off) // step + 1)
                        or (off // (-step) + 1)
  local cnt = math.random(0, cap)
  ffi.array_fill(a, nil, cnt, off, 0, step)
  for i = 0, n - 1 do
    local d = i - off
    local hit = false
    if step > 0 then
      if d >= 0 and d % step == 0 then hit = d // step < cnt end
    else
      if d <= 0 and (-d) % (-step) == 0 then hit = (-d) // (-step) < cnt end
    end
    H.eq(a[i], hit and 0 or -1, "nil strided " .. i)
  end
end

for _ = 1, 200 do
  local n = math.random(2, 16)
  local a = ffi.new("char[?]", n)
  local off = math.random(0, n - 1)
  local step = math.random(1, 3)
  local cap = (n - 1 - off) // step + 1
  local cnt = math.random(0, math.min(cap, 8))
  ffi.array_fill(a, "abcdefgh", cnt, off, 0, step)
  for i = 0, n - 1 do
    local d = i - off
    if d >= 0 and d % step == 0 and d // step < cnt then
      H.eq(a[i], string.byte("abcdefgh", d // step + 1),
           "string strided " .. i)
    end
  end
end

for _ = 1, 100 do
  local a = ffi.new("int[8]", {7, 7, 7, 7, 7, 7, 7, 7})
  H.raises(function () ffi.array_fill(a, {1, "bad"}, 2, 0, 0, 2) end,
           "cannot convert")
  H.eq(a[0], 7, "strided error atomic")
  H.raises(function () ffi.array_fill(a, 1, 9, 0, 0, 2) end,
           "range exceeds array")
end

print("ffi/391_array_fill_step_fuzz ok")
