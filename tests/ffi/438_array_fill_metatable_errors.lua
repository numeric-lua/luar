-- ffi/438_array_fill_metatable_errors.lua -- metatable errors propagate
-- through the single-element table fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

do
  local t = setmetatable({}, {
    __len = function () error("len boom") end,
    __index = function () return 1 end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 0, 0, 2) end, "len boom")
  H.eq(a[0], 7, "len error atomic")
end

do
  local t = setmetatable({}, {
    __len = function () return "bad" end,
    __index = function () return 1 end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 0, 0, 2) end,
           "not an integer")
  H.eq(a[0], 7, "len type error atomic")
end

do
  local t = setmetatable({}, {
    __index = function () error("index boom") end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 0, 0, 2) end, "index boom")
  H.eq(a[0], 7, "index error atomic")
end

do
  local t = setmetatable({}, {
    __len = function () return -5 end,
    __index = function () return 1 end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 0, 0, 2) end,
           "invalid table length")
  H.eq(a[0], 7, "negative len atomic")
end

do
  local t = setmetatable({}, {
    __len = function () return 1 end,
    __index = function () error("convert boom") end,
  })
  local a = ffi.new("int[2]", {7, 7})
  H.raises(function () ffi.array_fill(a, t, 1, 1, 0, 2) end,
           "convert boom")
  H.eq(a[1], 7, "value error atomic")
end

print("ffi/438_array_fill_metatable_errors ok")
