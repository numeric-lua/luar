-- ffi/321_array_fill.lua -- ffi.array_fill bulk table-to-array assignment.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("double[4]")
  ffi.array_fill(a, {1.5, 2.5, 3.5})
  H.eq(a[0], 1.5, "double first")
  H.eq(a[1], 2.5, "double second")
  H.eq(a[2], 3.5, "double third")
  H.eq(a[3], 0.0, "double untouched")
end

do
  local a = ffi.new("int64_t[4]")
  ffi.array_fill(a, {1, -2, 2^40})
  H.check(a[0] == ffi.new("int64_t", 1), "int64 one")
  H.check(a[1] == ffi.new("int64_t", -2), "int64 negative")
  H.check(a[2] == ffi.new("int64_t", 2^40), "int64 large")
  H.check(a[3] == ffi.new("int64_t", 0), "int64 untouched")
end

do
  local a = ffi.new("float[2]")
  ffi.array_fill(a, {1.1, 2.2})
  H.check(math.abs(a[0] - 1.1) < 1e-6, "float first")
  H.check(math.abs(a[1] - 2.2) < 1e-6, "float second")
end

do
  local a = ffi.new("int32_t[5]", {9, 9, 9, 9, 9})
  ffi.array_fill(a, {1, 2}, 2)
  H.eq(a[0], 1, "prefix first")
  H.eq(a[1], 2, "prefix second")
  H.eq(a[2], 9, "prefix untouched")
end

do
  local a = ffi.new("uint16_t[3]")
  local p = ffi.cast("uint16_t *", a)
  ffi.array_fill(p, {7, 8, 9}, 3)
  H.eq(a[0], 7, "pointer first")
  H.eq(a[1], 8, "pointer second")
  H.eq(a[2], 9, "pointer third")
  H.eq(ffi.array_fill(a, {}), a, "returns cdata")
  local scalar = ffi.new("uint16_t", 11)
  local one = ffi.new("uint16_t[1]")
  ffi.array_fill(one, {scalar})
  H.eq(one[0], 11, "cdata scalar value")
  H.raises(function () ffi.array_fill(a, {"x"}) end,
           "cannot convert string to")
  H.raises(function () ffi.array_fill(a, {1, 2, 3, 4}) end,
           "exceeds array")
  H.raises(function () ffi.array_fill(ffi.cast("int32_t *", 0), {1}, 1) end,
           "NULL pointer")
  H.raises(function () ffi.array_fill(a, {1}, 1, -1) end,
           "offset must be non%-negative")
  H.raises(function () ffi.array_fill(a, {1, 2, 3}, 3, 1) end,
           "range exceeds array")
end

do
  local a = ffi.new("int32_t[5]", {9, 9, 9, 9, 9})
  ffi.array_fill(a, {1, 2}, 2, 2)
  H.eq(a[0], 9, "offset start untouched")
  H.eq(a[2], 1, "offset first")
  H.eq(a[3], 2, "offset second")
  H.eq(a[4], 9, "offset tail untouched")
end

do
  local a = ffi.new("double[4]")
  local src = ffi.new("double[3]", {1.5, 2.5, 3.5})
  ffi.array_fill(a, src, 2, 1)
  H.eq(a[0], 0.0, "cdata offset untouched")
  H.eq(a[1], 1.5, "cdata offset first")
  H.eq(a[2], 2.5, "cdata offset second")
  H.eq(a[3], 0.0, "cdata offset tail")
  local p = ffi.cast("double *", a)
  ffi.array_fill(p, src, 3, 0)
  H.eq(a[0], 1.5, "cdata pointer first")
  H.eq(a[2], 3.5, "cdata pointer third")
end

do
  local a = ffi.new("int64_t[3]")
  local src = ffi.new("int64_t[2]", {1, -2})
  ffi.array_fill(a, src, 2, 1)
  H.check(a[1] == ffi.new("int64_t", 1), "int64 cdata first")
  H.check(a[2] == ffi.new("int64_t", -2), "int64 cdata second")
end

do
  local a = ffi.new("double[3]")
  local src = ffi.new("int32_t[3]", {-1, 2, 3})
  ffi.array_fill(a, src)
  H.eq(a[0], -1.0, "int32->double first")
  H.eq(a[1], 2.0, "int32->double second")
  H.eq(a[2], 3.0, "int32->double third")
end

do
  local a = ffi.new("int32_t[3]")
  local src = ffi.new("double[3]", {1.9, -2.9, 3.1})
  ffi.array_fill(a, src)
  H.eq(a[0], 1, "double->int32 first")
  H.eq(a[1], -2, "double->int32 negative")
  H.eq(a[2], 3, "double->int32 third")
end

do
  local a = ffi.new("int64_t[2]")
  local src = ffi.new("double[2]", {1.5, -2.5})
  ffi.array_fill(a, src)
  H.check(a[0] == ffi.new("int64_t", 1), "double->int64 first")
  H.check(a[1] == ffi.new("int64_t", -2), "double->int64 negative")
end

do
  local a = ffi.new("double[2]")
  local src = ffi.new("int64_t[2]", {-9000000000, 42})
  ffi.array_fill(a, src)
  H.eq(a[0], -9000000000.0, "int64->double large")
  H.eq(a[1], 42.0, "int64->double small")
end

do
  local a = ffi.new("double[3]")
  ffi.array_fill(a, {10, 20, 30, 40}, 2, 0, 1)
  H.eq(a[0], 20.0, "table source offset first")
  H.eq(a[1], 30.0, "table source offset second")
  H.eq(a[2], 0.0, "table source offset tail")
end

do
  local a = ffi.new("double[4]")
  local src = ffi.new("double[3]", {1.5, 2.5, 3.5})
  ffi.array_fill(a, src, nil, 1, 1)
  H.eq(a[0], 0.0, "cdata source offset start")
  H.eq(a[1], 2.5, "cdata source offset first")
  H.eq(a[2], 3.5, "cdata source offset second")
  H.eq(a[3], 0.0, "cdata source offset tail")
end

do
  local a = ffi.new("double[3]")
  local src = ffi.new("int32_t[4]", {1, 2, 3, 4})
  ffi.array_fill(a, src, 2, 1, 1)
  H.eq(a[1], 2.0, "mixed source offset first")
  H.eq(a[2], 3.0, "mixed source offset second")
  H.eq(a[0], 0.0, "mixed source offset start")
end

do
  local a = ffi.new("int32_t[3]")
  local src = ffi.new("int32_t[4]", {1, 2, 3, 4})
  local p = ffi.cast("int32_t *", src)
  ffi.array_fill(a, p, 2, 0, 2)
  H.eq(a[0], 3, "pointer source offset first")
  H.eq(a[1], 4, "pointer source offset second")
  H.eq(a[2], 0, "pointer source offset tail")
  H.raises(function () ffi.array_fill(a, src, 2, 0, 3) end,
           "source range exceeds array")
  H.raises(function () ffi.array_fill(a, {1, 2}, 2, 0, 1) end,
           "source range exceeds table")
  H.raises(function () ffi.array_fill(a, {1}, 1, 0, -1) end,
           "source offset must be non%-negative")
end

print("ffi/321_array_fill ok")
