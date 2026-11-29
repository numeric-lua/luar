-- ffi/336_nested_array_iter.lua -- fixed array elements as references.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local a = ffi.new("char[3][4]")
a[0][0], a[0][1] = string.byte("a"), string.byte("b")
a[1][0] = string.byte("c")
a[2][0] = string.byte("d")

do
  local n = 0
  for i, v in ffi.array_iter(a) do
    n = n + 1
    H.eq(i, n, "nested iter index")
    H.eq(v[0], a[i - 1][0], "nested iter element")
  end
  H.eq(n, 3, "nested iter count")
end

do
  local n = 0
  for v in ffi.array_values(a) do
    n = n + 1
    H.check(ffi.string(v):sub(1, 1) == ({"a", "c", "d"})[n], "nested values")
  end
  H.eq(n, 3, "nested values count")
end

do
  local t = ffi.array_totable(a)
  H.eq(#t, 3, "nested table length")
  H.eq(ffi.string(t[1]):sub(1, 1), "a", "nested table first")
  H.eq(ffi.string(t[3]):sub(1, 1), "d", "nested table last")
  t[1][1] = string.byte("z")
  H.eq(a[0][1], string.byte("z"), "nested reference writes source")
end

do
  local p = ffi.cast("char (*)[4]", a)
  local want = {"c", "d"}
  local seen = 0
  for _, v in ffi.array_iter(p, 2, 1) do
    seen = seen + 1
    H.eq(ffi.string(v):sub(1, 1), want[seen], "nested pointer offset")
  end
  H.eq(seen, 2, "nested pointer count")
end

do
  H.raises(function () for _ in ffi.array_numbers(a) do end end,
           "not numeric")
  H.raises(function () ffi.array_number_table(a) end, "not numeric")
end

print("ffi/336_nested_array_iter ok")
