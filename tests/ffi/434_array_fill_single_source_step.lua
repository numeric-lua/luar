-- ffi/434_array_fill_single_source_step.lua -- one-element fills ignore
-- source steps beyond selecting the single offset.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local a = ffi.new("char[2]")
  ffi.array_fill(a, "abc", 1, 0, 2, 1, -1)
  H.eq(a[0], string.byte("c"), "string single source step")
end

do
  local t = setmetatable({}, {__index = function (_, k) return k end})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, t, 1, 1, 2, 2, -2)
  H.eq(a[1], 3, "lazy single source step")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local a = ffi.new("int[2]")
  ffi.array_fill(a, src, 1, 0, 2, 1, -2)
  H.eq(a[0], 3, "cdata single source step")
end

do
  local src = ffi.new("int[4]", {1, 2, 3, 4})
  local p = ffi.cast("int *", src)
  local a = ffi.new("int[2]")
  ffi.array_fill(a, p, 1, 1, 2, 2, -1)
  H.eq(a[1], 3, "pointer single source step")
end

do
  local a = ffi.new("int[2]")
  H.raises(function () ffi.array_fill(a, 1, 1, 0, 0, 2, 0) end,
           "step must be non%-zero")
end

print("ffi/434_array_fill_single_source_step ok")
