-- tests/ffi/469_ffi_callback_casts.lua -- casting Lua functions to C
-- function pointers: scalar and pointer arguments, repeated calls, identity.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/469_ffi_callback_casts: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")

ffi.cdef[[
int abs (int);
void qsort (void *base, size_t nmemb, size_t size,
            int (*compar)(const void *, const void *));
int fn_apply (int (*fn)(int), int x);
int cb_int (int (*cb)(int), int n);
]]

-- A scalar callback keeps its Lua state across calls and is called from Lua.
local calls = 0
local twice = ffi.cast("int (*)(int)", function (x)
  calls = calls + 1
  return x * 2
end)
H.eq(twice(21), 42, "direct call of a cast callback")
H.eq(twice(3) + twice(4), 14, "repeated cast-callback calls")
H.eq(calls, 3, "callback invocation count")
H.check(ffi.istype("int (*)(int)", twice), "cast callback keeps its ctype")

-- Zero, three and floating-point arguments and returns.
local noargs = ffi.cast("int (*)(void)", function () return 77 end)
H.eq(noargs() + noargs(), 154, "zero-argument callback")
local three = ffi.cast("int (*)(int, int, int)",
                       function (a, m, c) return a * 100 + m * 10 + c end)
H.eq(three(1, 2, 3), 123, "three scalar arguments")
H.eq(three(4, 5, 6), 456, "three scalar arguments, second call")
local dbl = ffi.cast("double (*)(int, double)",
                     function (a, x) return a + x end)
H.near(dbl(3, 2.5), 5.5, 1e-12, "double argument and return")

-- Pointer arguments are cdata: read through them and write back.
local strlen_cb = ffi.cast("size_t (*)(const char *)",
                           function (s) return #ffi.string(s) end)
H.eq(tonumber(strlen_cb("hello")), 5, "string pointer argument")
H.eq(tonumber(strlen_cb("")), 0, "empty string pointer argument")
H.eq(tonumber(strlen_cb("a\0b")), 1, "pointer argument stops at an embedded NUL")
local inc = ffi.cast("void (*)(int *)", function (p) p[0] = p[0] + 1 end)
local values = ffi.new("int[3]", { 1, 2, 3 })
inc(values)
inc(values + 1)
inc(values + 2)
H.eq(values[0], 2, "callback writes through a pointer")
H.eq(values[2], 4, "callback writes through an interior pointer")
local is_null = ffi.cast("int (*)(void *)", function (p)
  if p == nil then return 1 end
  return 0
end)
H.eq(is_null(nil), 1, "a NULL argument reaches the callback as nil")
H.eq(is_null(ffi.NULL), 1, "ffi.NULL reaches the callback as nil")
H.eq(is_null(values), 0, "a live pointer is not nil")

-- C function-pointer identity, independent of the concrete address.
local abs_cast = ffi.cast("int (*)(int)", ffi.C.abs)
H.eq(abs_cast(-9), 9, "call through a cast C function pointer")
H.check(abs_cast == ffi.cast("int (*)(int)", ffi.C.abs),
        "repeated casts of a C function are equal")
H.check(ffi.cast("void *", abs_cast) == ffi.cast("void *", ffi.C.abs),
        "cast pointer and the C function share an address")
H.check(ffi.cast("int (*)(int)", ffi.cast("void *", abs_cast)) == abs_cast,
        "function pointer survives a void * round-trip")

-- A Lua function converts implicitly when a C parameter is a function pointer.
local h = S.helper()
H.eq(h.fn_apply(twice, 6), 12, "a callback cdata passed to C")
H.eq(h.fn_apply(function (x) return x + 1 end, 6), 7,
     "an implicit Lua-function conversion at a call site")
H.eq(h.cb_int(function (x) return x * x end, 9), 81,
     "another implicit callback parameter type")

-- Pointer arguments through qsort, called twice on the same array.
local cmp = ffi.cast("int (*)(const void *, const void *)", function (a, m)
  local x = ffi.cast("const int *", a)[0]
  local y = ffi.cast("const int *", m)[0]
  if x < y then return -1 elseif x > y then return 1 end
  return 0
end)
local arr = ffi.new("int[7]", { 5, 2, 9, 1, 7, 3, 8 })
local ordered = { 1, 2, 3, 5, 7, 8, 9 }
ffi.C.qsort(arr, 7, ffi.sizeof("int"), cmp)
for i = 0, 6 do H.eq(arr[i], ordered[i + 1],
                     "qsort result with a cast comparator") end
ffi.C.qsort(arr, 7, ffi.sizeof("int"), cmp)
for i = 0, 6 do H.eq(arr[i], ordered[i + 1], "second qsort result") end
H.eq(cmp(arr, arr), 0, "comparing a pointer with itself through a callback")

print("ffi/469_ffi_callback_casts ok")
