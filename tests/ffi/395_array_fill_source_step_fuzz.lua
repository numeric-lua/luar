-- ffi/395_array_fill_source_step_fuzz.lua -- randomized strided sources.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x395)

for _ = 1, 200 do
  local m = math.random(1, 10)
  local t = {}
  for i = 1, m do t[i] = math.random(-20, 20) end
  local step = math.random(-3, 3)
  if step == 0 then step = 1 end
  local soff
  if step > 0 then soff = math.random(0, m - 1)
  else soff = math.random(0, m - 1) end
  local cnt = (step > 0) and ((m - 1 - soff) // step + 1)
                        or (soff // (-step) + 1)
  local a = ffi.new("int[?]", cnt)
  ffi.array_fill(a, t, cnt, 0, soff, 1, step)
  for i = 0, cnt - 1 do
    local si = soff + i * step
    H.eq(a[i], t[si + 1], "table source fuzz " .. i)
  end
end

for _ = 1, 200 do
  local m = math.random(1, 10)
  local s = string.rep("x", m)
  local step = math.random(1, 3)
  local soff = math.random(0, m - 1)
  local cnt = (m - 1 - soff) // step + 1
  local a = ffi.new("char[?]", cnt)
  ffi.array_fill(a, s, cnt, 0, soff, 1, step)
  for i = 0, cnt - 1 do
    H.eq(a[i], string.byte("x"), "string source fuzz " .. i)
  end
end

for _ = 1, 200 do
  local m = math.random(2, 10)
  local src = ffi.new("int[?]", m)
  for i = 0, m - 1 do src[i] = i end
  local step = math.random(-3, 3)
  if step == 0 then step = 1 end
  local soff = (step > 0) and math.random(0, m - 1)
                        or math.random(0, m - 1)
  local cnt = (step > 0) and ((m - 1 - soff) // step + 1)
                        or (soff // (-step) + 1)
  local a = ffi.new("int[?]", cnt)
  ffi.array_fill(a, src, cnt, 0, soff, 1, step)
  for i = 0, cnt - 1 do
    H.eq(a[i], src[soff + i * step], "cdata source fuzz " .. i)
  end
end

for _ = 1, 100 do
  local m = 8
  local t = {1, 2, 3, 4, 5, 6, 7, 8}
  local a = ffi.new("int[3]")
  ffi.array_fill(a, t, 3, 0, nil, 1, -1)
  H.eq(a[0], 8, "reverse default first")
  H.eq(a[2], 6, "reverse default third")
end

for _ = 1, 100 do
  local a = ffi.new("int[8]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(a, p, 2, 0, nil, 1, -1) end,
           "source offset required")
  H.raises(function () ffi.array_fill(a, 1, 2, 0, 0, 1, 2) end,
           "source step requires an array source")
end

print("ffi/395_array_fill_source_step_fuzz ok")
