-- ffi/416_array_step_empty.lua -- empty arrays with signed strides.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[0]")
  local n = 0
  for _ in ffi.array_iter(a, nil, nil, -1) do n = n + 1 end
  H.eq(n, 0, "empty iter reverse")
  H.eq(#ffi.array_totable(a, nil, nil, -1), 0, "empty totable reverse")
end

do
  local a = ffi.new("char[0]")
  H.eq(ffi.array_string(a, nil, nil, -1), "", "empty string reverse")
  H.eq(ffi.array_cstring(a, nil, nil, -1), "", "empty cstring reverse")
end

do
  local a = ffi.new("int[0]")
  ffi.array_fill(a, 7, nil, nil, 0, -1)
  H.eq(ffi.sizeof(a), 0, "empty fill reverse")
end

do
  local a = ffi.new("int[4]")
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_totable(p, nil, nil, -1) end,
           "offset required for a negative pointer step")
  H.raises(function () ffi.array_iter(p, nil, nil, -1) end,
           "offset required for a negative pointer step")
end

do
  local a = ffi.new("int[0]")
  local c = ffi.new("char[0]")
  H.raises(function () ffi.array_totable(a, 1, nil, -1) end,
           "range exceeds array")
  H.raises(function () ffi.array_string(c, 1, nil, -1) end,
           "range exceeds array")
end

print("ffi/416_array_step_empty ok")
