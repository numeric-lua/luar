-- ffi/334_pointer_iter.lua -- pointer-valued elements in the bulk APIs.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local aa = ffi.new("char[3]", "aa")
local bb = ffi.new("char[3]", "bb")
local a = ffi.new("const char *[4]")
a[0], a[1] = aa, bb

do
  local n, first, second = 0, nil, nil
  for i, v in ffi.array_iter(a) do
    n = n + 1
    H.eq(i, n, "pointer iter index")
    if i == 1 then first = v elseif i == 2 then second = v end
  end
  H.eq(n, 4, "pointer iter count")
  H.eq(ffi.string(first), "aa", "pointer iter first")
  H.eq(ffi.string(second), "bb", "pointer iter second")
end

do
  local n = 0
  for v in ffi.array_values(a, 2) do
    n = n + 1
    H.eq(ffi.string(v), n == 1 and "aa" or "bb", "pointer values")
  end
  H.eq(n, 2, "pointer values count")
end

do
  local t = ffi.array_totable(a)
  H.eq(#t, 4, "pointer table length")
  H.eq(ffi.string(t[1]), "aa", "pointer table first")
  H.eq(ffi.string(t[2]), "bb", "pointer table second")
  H.eq(t[3], nil, "pointer table null")
end

do
  local p = ffi.cast("const char **", a)
  local n = 0
  for _, v in ffi.array_iter(p, 1, 1) do
    n = n + 1
    H.eq(ffi.string(v), "bb", "pointer source offset")
  end
  H.eq(n, 1, "pointer source offset count")
  H.eq(ffi.array_totable(p, 1, 3)[1], nil, "pointer table null slice")
end

do
  H.raises(function () for _ in ffi.array_numbers(a) do end end,
           "not numeric")
  H.raises(function () ffi.array_number_table(a) end, "not numeric")
  local fp = ffi.new("int (*[2])(void)")
  local n = 0
  for _ in ffi.array_iter(fp) do n = n + 1 end
  H.eq(n, 2, "function pointer index")
end

print("ffi/334_pointer_iter ok")
