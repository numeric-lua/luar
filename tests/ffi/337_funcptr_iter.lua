-- ffi/337_funcptr_iter.lua -- function-pointer-valued array elements.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
int abs(int);
typedef int (*F337_Fn)(int);
]]

local f = ffi.cast("F337_Fn", ffi.C.abs)
local a = ffi.new("F337_Fn[3]")
a[0], a[1] = f, f

do
  local n, sum = 0, 0
  for i, v in ffi.array_iter(a) do
    n = n + 1
    H.eq(i, n, "funcptr iter index")
    if v ~= nil then sum = sum + v(-n) end
  end
  H.eq(n, 3, "funcptr iter count")
  H.eq(sum, 3, "funcptr iter calls")
end

do
  local sum = 0
  for v in ffi.array_values(a, 2) do sum = sum + v(-4) end
  H.eq(sum, 8, "funcptr values calls")
end

do
  local t = ffi.array_totable(a, 2)
  H.eq(t[1](-5), 5, "funcptr table first")
  H.eq(t[2](-6), 6, "funcptr table second")
  H.eq(ffi.array_totable(a)[3], nil, "funcptr table null")
end

do
  local p = ffi.cast("F337_Fn *", a)
  local sum = 0
  for _, v in ffi.array_iter(p, 1, 1) do sum = sum + v(-7) end
  H.eq(sum, 7, "funcptr pointer offset")
end

do
  H.raises(function () for _ in ffi.array_numbers(a) do end end,
           "not numeric")
  H.raises(function () ffi.array_number_table(a) end, "not numeric")
end

print("ffi/337_funcptr_iter ok")
