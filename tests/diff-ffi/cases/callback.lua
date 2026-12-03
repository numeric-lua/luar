-- diff-ffi/callback.lua -- a Lua callback called from C (qsort).
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
void qsort (void *base, size_t nmemb, size_t size,
            int (*compar)(const void *, const void *));
]]
local values = ffi.new("int[5]", { 4, 1, 5, 2, 3 })
local calls = 0
local comparator = function (a, b)
  calls = calls + 1
  local left = ffi.cast("const int *", a)[0]
  local right = ffi.cast("const int *", b)[0]
  if left < right then return -1 elseif left > right then return 1 end
  return 0
end
ffi.C.qsort(values, 5, ffi.sizeof("int"), comparator)
local sorted = {}
for i = 0, 4 do sorted[#sorted + 1] = n(values[i]) end
print(table.concat(sorted, ","))
print(calls > 0 and "called" or "not-called")
