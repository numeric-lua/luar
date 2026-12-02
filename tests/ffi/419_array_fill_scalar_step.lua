-- ffi/419_array_fill_scalar_step.lua -- repeated scalar cdata sources with
-- destination steps.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local src = ffi.new("double", 1e300)
  local a = ffi.new("int64_t[4]", {7, 7, 7, 7})
  ffi.array_fill(a, src, 2, 0, 0, 2)
  H.eq(a[0], 0, "scalar cdata step overflow first")
  H.eq(a[2], 0, "scalar cdata step overflow second")
end

do
  local src = ffi.new("double", 2.9)
  local a = ffi.new("int[4]", {7, 7, 7, 7})
  ffi.array_fill(a, src, 2, 1, 0, 2)
  H.eq(a[1], 2, "scalar cdata step truncation first")
  H.eq(a[3], 2, "scalar cdata step truncation second")
end

do
  local src = ffi.new("int", 5)
  local a = ffi.new("int[8]")
  ffi.array_fill(a, src, nil, 0, 0, 3)
  H.eq(a[0], 5, "scalar cdata default first")
  H.eq(a[3], 5, "scalar cdata default second")
  H.eq(a[6], 5, "scalar cdata default third")
end

do
  local src = ffi.new("int", 1)
  local a = ffi.new("int[2]")
  H.raises(function () ffi.array_fill(a, src, 2, 0, 0, 3) end,
           "range exceeds array")
  H.eq(a[0], 0, "scalar cdata step atomic")
end

do
  local src = ffi.new("int", 1)
  local p = ffi.cast("int *", ffi.new("int[2]"))
  H.raises(function () ffi.array_fill(p, src, nil, 0, 0, 2) end,
           "count required for a pointer")
end

print("ffi/419_array_fill_scalar_step ok")
