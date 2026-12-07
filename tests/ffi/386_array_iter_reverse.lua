-- ffi/386_array_iter_reverse.lua -- negative strides for bulk iterators.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

if jit.status() ~= true then
  print("ffi/386_array_iter_reverse: skipped (no native target)")
  return
end

local a = ffi.new("int[10]")
for i = 0, 9 do a[i] = i end

do
  local want = {9, 8, 7, 6, 5, 4, 3, 2, 1, 0}
  local n = 0
  for i, v in ffi.array_iter(a, nil, 9, -1) do
    n = n + 1
    H.eq(i, n, "reverse iter index")
    H.eq(v, want[n], "reverse iter value")
  end
  H.eq(n, 10, "reverse iter count")
end

do
  local sum = 0
  for v in ffi.array_values(a, 3, 8, -2) do sum = sum + v end
  H.eq(sum, 18, "reverse values sum")
end

do
  local sum = 0
  for v in ffi.array_numbers(a, 3, 5, -2) do sum = sum + v end
  H.eq(sum, 9, "reverse numbers sum")
end

do
  local p = ffi.cast("int *", a)
  local sum = 0
  for _, v in ffi.array_iter(p, 3, 7, -3) do sum = sum + v end
  H.eq(sum, 12, "pointer reverse sum")
  H.raises(function () ffi.array_iter(p, 1, 0, 0) end,
           "step must be non%-zero")
end

do
  local n = 100000
  local big = ffi.new("int[?]", n)
  for i = 0, n - 1 do big[i] = 1 end
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  local sum = 0
  for v in ffi.array_values(big, n // 2, n - 1, -2) do sum = sum + v end
  H.eq(sum, n // 2, "reverse values traced")
  local st = jit.stats()
  H.check(st.ir_compiled >= 1, "reverse trace compiled")
  H.check(st.ir_executed >= 1, "reverse trace executed")
end

print("ffi/386_array_iter_reverse ok")
