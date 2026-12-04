-- diff-ffi/callback_casts.lua -- Lua functions cast to C function pointers:
-- scalar and pointer arguments, repeated calls and C pointer identity.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

ffi.cdef[[
int abs (int);
void qsort (void *base, size_t nmemb, size_t size,
            int (*compar)(const void *, const void *));
]]

local calls = 0
local twice = ffi.cast("int (*)(int)", function (x)
  calls = calls + 1
  return x * 2
end)
print(n(twice(21)), n(twice(3) + twice(4)))
print(n(calls))
print(b(ffi.istype("int (*)(int)", twice)))

local noargs = ffi.cast("int (*)(void)", function () return 77 end)
print(n(noargs()), n(noargs()))

local three = ffi.cast("int (*)(int, int, int)",
                       function (a, m, c) return a * 100 + m * 10 + c end)
print(n(three(1, 2, 3)), n(three(4, 5, 6)))

local dbl = ffi.cast("double (*)(int, double)",
                     function (a, x) return a + x end)
print(string.format("%.2f", tonumber(dbl(3, 2.5))))

local strlen_cb = ffi.cast("size_t (*)(const char *)",
                           function (s) return #ffi.string(s) end)
print(n(strlen_cb("hello")), n(strlen_cb("")), n(strlen_cb("a\0b")))

-- Pointer arguments arrive as cdata that can be dereferenced or written.
local inc = ffi.cast("void (*)(int *)", function (p) p[0] = p[0] + 1 end)
local values = ffi.new("int[3]", { 1, 2, 3 })
inc(values)
inc(values + 1)
inc(values + 2)
print(n(values[0]), n(values[1]), n(values[2]))

local is_null = ffi.cast("int (*)(void *)", function (p)
  if p == nil then return 1 end
  return 0
end)
print(n(is_null(nil)), n(is_null(ffi.NULL)), n(is_null(values)))

-- C function-pointer identity: casting the same C function twice yields the
-- same pointer, and the cast survives a round-trip through void *.
local abs_cast = ffi.cast("int (*)(int)", ffi.C.abs)
print(n(abs_cast(-9)), n(abs_cast(9)))
print(b(abs_cast == ffi.cast("int (*)(int)", ffi.C.abs)))
print(b(ffi.cast("void *", abs_cast) == ffi.cast("void *", ffi.C.abs)))
print(b(ffi.cast("int (*)(int)", ffi.cast("void *", abs_cast)) == abs_cast))

-- A C callback taking two pointer arguments, invoked more than once.
local cmp = ffi.cast("int (*)(const void *, const void *)", function (a, m)
  local x = ffi.cast("const int *", a)[0]
  local y = ffi.cast("const int *", m)[0]
  if x < y then return -1 elseif x > y then return 1 end
  return 0
end)
local arr = ffi.new("int[7]", { 5, 2, 9, 1, 7, 3, 8 })
ffi.C.qsort(arr, 7, ffi.sizeof("int"), cmp)
local out = {}
for i = 0, 6 do out[#out + 1] = n(arr[i]) end
print(table.concat(out, ","))
ffi.C.qsort(arr, 7, ffi.sizeof("int"), cmp)
local out2 = {}
for i = 0, 6 do out2[#out2 + 1] = n(arr[i]) end
print(table.concat(out2, ","))
print(n(cmp(arr, arr)))
