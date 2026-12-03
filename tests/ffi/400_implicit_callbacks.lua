-- tests/ffi/400_implicit_callbacks.lua -- a Lua function passed where a C
-- function pointer is expected becomes a callback, like LuaJIT.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/400_implicit_callbacks: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")

ffi.cdef[[
void qsort (void *base, size_t nmemb, size_t size,
            int (*compar)(const void *, const void *));
]]

local function sorted (values)
  local array = ffi.new("int[?]", #values, values)
  local comparator = function (a, b)
    local left = ffi.cast("const int *", a)[0]
    local right = ffi.cast("const int *", b)[0]
    if left < right then return -1 elseif left > right then return 1 end
    return 0
  end
  ffi.C.qsort(array, #values, ffi.sizeof("int"), comparator)
  local out = {}
  for i = 0, #values - 1 do out[#out + 1] = array[i] end
  return out
end

local ordered = sorted({ 4, 1, 5, 2, 3 })
H.eq(table.concat(ordered, ","), "1,2,3,4,5", "qsort with implicit callback")

local add = ffi.cast("int (*)(int, int)", function (a, b) return a + b end)
H.eq(add(2, 3), 5, "cast function to a function pointer")
H.check(ffi.istype("int (*)(int, int)", add), "callback keeps its ctype")

local called = 0
local twice = ffi.cast("int (*)(int)", function (x) called = called + 1; return x * 2 end)
H.eq(twice(4) + twice(5), 18, "callback is reusable")
H.eq(called, 2, "callback invocation count")

H.raises(function ()
  ffi.cast("int (*)(...)", function () return 0 end)
end, "variadic")
H.raises(function ()
  ffi.cast("int (int)", function () return 0 end)
end, "function")

print("ffi/400_implicit_callbacks ok")
