-- ffi/390_array_fill_step.lua -- strided destination fills.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("int[7]")
  ffi.array_fill(a, 9, 3, 1, 0, 2)
  local want = {0, 9, 0, 9, 0, 9, 0}
  for i = 0, 6 do H.eq(a[i], want[i + 1], "scalar step " .. i) end
end

do
  local a = ffi.new("int[7]")
  ffi.array_fill(a, {1, 2, 3}, 3, 0, 0, 2)
  local want = {1, 0, 2, 0, 3, 0, 0}
  for i = 0, 6 do H.eq(a[i], want[i + 1], "table step " .. i) end
end

do
  local a = ffi.new("char[6]")
  ffi.array_fill(a, "abc", 3, 1, 0, 2)
  H.eq(a[1], string.byte("a"), "string step first")
  H.eq(a[3], string.byte("b"), "string step second")
  H.eq(a[5], string.byte("c"), "string step third")
  H.eq(a[2], 0, "string step gap")
end

do
  local a = ffi.new("int[6]")
  ffi.array_fill(a, 9, 3, 5, 0, -2)
  local want = {0, 9, 0, 9, 0, 9}
  for i = 0, 5 do H.eq(a[i], want[i + 1], "reverse step " .. i) end
  local b = ffi.new("int[4]")
  ffi.array_fill(b, nil, 2, 3, 0, -2)
  H.eq(b[1], 0, "nil reverse first")
  H.eq(b[3], 0, "nil reverse second")
end

do
  local a = ffi.new("int[7]")
  ffi.array_fill(a, 9, nil, 0, 0, 2)
  local want = {9, 0, 9, 0, 9, 0, 9}
  for i = 0, 6 do H.eq(a[i], want[i + 1], "default scalar step " .. i) end
  local b = ffi.new("int[7]")
  ffi.array_fill(b, {1, 2, 3, 4}, nil, 0, 0, 2)
  local twant = {1, 0, 2, 0, 3, 0, 4}
  for i = 0, 6 do H.eq(b[i], twant[i + 1], "default table step " .. i) end
  local s = ffi.new("char[6]")
  ffi.array_fill(s, "abc", nil, 0, 0, 2)
  H.eq(s[0], string.byte("a"), "default string first")
  H.eq(s[2], string.byte("b"), "default string second")
  H.eq(s[4], string.byte("c"), "default string third")

  local c = ffi.new("int[5]", {7, 7, 7, 7, 7})
  ffi.array_fill(c, nil, nil, 0, 0, 2)
  H.eq(c[0], 0, "default nil first")
  H.eq(c[4], 0, "default nil last")
end

do
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  local p = ffi.cast("int *", a)
  H.raises(function () ffi.array_fill(p, 1, nil, 0, 0, 2) end,
           "count required for a pointer")
  H.raises(function () ffi.array_fill(a, {1, "bad"}, 2, 0, 0, 2) end,
           "cannot convert")
  H.eq(a[0], 7, "stride table error atomic")
  H.raises(function () ffi.array_fill(a, 1, 3, 1, 0, 2) end,
           "range exceeds array")
end

print("ffi/390_array_fill_step ok")
