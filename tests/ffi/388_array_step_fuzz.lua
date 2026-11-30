-- ffi/388_array_step_fuzz.lua -- deterministic strided iterator checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x388)

for _ = 1, 500 do
  local n = math.random(1, 20)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = math.random(-50, 50) end
  local step = math.random(1, 5)
  local off = math.random(0, n - 1)
  local cnt = (n - 1 - off) // step + 1
  local k = 0
  for i, v in ffi.array_iter(a, cnt, off, step) do
    k = k + 1
    H.eq(i, k, "forward iter index")
    H.eq(v, a[off + (k - 1) * step], "forward iter value")
  end
  H.eq(k, cnt, "forward iter count")
end

for _ = 1, 500 do
  local n = math.random(1, 20)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = math.random(-50, 50) end
  local step = -math.random(1, 5)
  local off = n - 1
  local cnt = off // (-step) + 1
  local sum = 0
  local k = 0
  for v in ffi.array_values(a, cnt, off, step) do
    sum = sum + v
    k = k + 1
    H.eq(v, a[off + (k - 1) * step], "reverse values value")
  end
  H.eq(k, cnt, "reverse values count")
  local sum2 = 0
  for v in ffi.array_numbers(a, cnt, off, step) do sum2 = sum2 + v end
  H.eq(sum2, sum, "reverse numbers sum")
end

for _ = 1, 200 do
  local n = math.random(2, 20)
  local a = ffi.new("int[?]", n)
  for i = 0, n - 1 do a[i] = i end
  local step = -math.random(1, 4)
  local cnt = (n - 1) // (-step) + 1
  local t = ffi.array_totable(a, cnt, n - 1, step)
  H.eq(#t, cnt, "reverse totable count")
  H.eq(t[1], a[n - 1], "reverse totable first")
end

for _ = 1, 100 do
  local n = math.random(2, 20)
  local a = ffi.new("int[?]", n)
  local p = ffi.cast("int *", a)
  local step = -math.random(1, 3)
  local cnt = (n - 1) // (-step) + 1
  local k = 0
  for _, v in ffi.array_iter(p, cnt, n - 1, step) do
    k = k + 1
    H.eq(v, 0, "pointer reverse zero")
  end
  H.eq(k, cnt, "pointer reverse count")
end

print("ffi/388_array_step_fuzz ok")
