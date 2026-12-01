-- ffi/397_array_string_step_fuzz.lua -- deterministic strided string checks.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x397)

for _ = 1, 300 do
  local n = math.random(1, 16)
  local a = ffi.new("char[?]", n)
  for i = 0, n - 1 do a[i] = math.random(65, 90) end
  local step = math.random(1, 3)
  local off = math.random(0, n - 1)
  local cnt = (n - 1 - off) // step + 1
  local want = {}
  for i = 0, cnt - 1 do want[#want + 1] = string.char(a[off + i * step]) end
  H.eq(ffi.array_string(a, nil, off, step), table.concat(want),
       "forward string step")
end

for _ = 1, 300 do
  local n = math.random(1, 16)
  local a = ffi.new("char[?]", n)
  for i = 0, n - 1 do a[i] = math.random(65, 90) end
  local step = -math.random(1, 3)
  local off = n - 1
  local cnt = off // (-step) + 1
  local want = {}
  for i = 0, cnt - 1 do want[#want + 1] = string.char(a[off + i * step]) end
  H.eq(ffi.array_string(a, nil, nil, step), table.concat(want),
       "reverse string step")
end

for _ = 1, 200 do
  local n = math.random(2, 16)
  local a = ffi.new("char[?]", n)
  for i = 0, n - 1 do a[i] = math.random(65, 90) end
  local step = math.random(1, 2)
  local off = math.random(0, n - 1)
  local cnt = (n - 1 - off) // step + 1
  local stop = math.random(0, cnt - 1)
  a[off + stop * step] = 0
  local s = ffi.array_cstring(a, cnt, off, step)
  local want = {}
  for i = 0, stop - 1 do want[#want + 1] = string.char(a[off + i * step]) end
  H.eq(s, table.concat(want), "cstring strided NUL")
end

for _ = 1, 100 do
  local n = math.random(2, 16)
  local a = ffi.new("char[?]", n)
  for i = 0, n - 1 do a[i] = 65 end
  local p = ffi.cast("char *", a)
  H.raises(function () ffi.array_string(p, nil, 0, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_cstring(p, nil, 0, 2) end,
           "count required for a pointer")
end

for _ = 1, 100 do
  local a = ffi.new("char[4]")
  H.raises(function () ffi.array_string(a, 2, 0, 0) end,
           "step must be non%-zero")
  H.raises(function () ffi.array_cstring(a, 2, 0, 0) end,
           "step must be non%-zero")
end

print("ffi/397_array_string_step_fuzz ok")
