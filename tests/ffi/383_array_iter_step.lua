-- ffi/383_array_iter_step.lua -- strided iterator access.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("int[10]")
for i = 0, 9 do a[i] = i end

do
  local want = {1, 4, 7}
  local n = 0
  for i, v in ffi.array_iter(a, nil, 1, 3) do
    n = n + 1
    H.eq(i, n, "iter step index")
    H.eq(v, want[n], "iter step value")
  end
  H.eq(n, 3, "iter step count")
end

do
  local sum = 0
  for v in ffi.array_values(a, 3, 0, 2) do sum = sum + v end
  H.eq(sum, 6, "values step sum")
end

do
  local sum = 0
  for v in ffi.array_numbers(a, nil, 1, 3) do sum = sum + v end
  H.eq(sum, 12, "numbers step sum")
end

do
  local p = ffi.cast("int *", a)
  local sum = 0
  for _, v in ffi.array_iter(p, 2, 2, 2) do sum = sum + v end
  H.eq(sum, 6, "pointer step sum")
  H.raises(function () ffi.array_iter(p, 2, 0, 0) end,
           "step must be non%-zero")
end

do
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  local sum = 0
  for v in ffi.array_values(a, 5, 0, 2) do sum = sum + v end
  H.eq(sum, 20, "strided values traced fallback")
end

print("ffi/383_array_iter_step ok")
