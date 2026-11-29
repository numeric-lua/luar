-- ffi/315_array_bulk.lua -- ffi.array_totable / ffi.array_iter (Luar
-- extension) over cdata arrays and pointers.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[
typedef enum { E315_A = 1, E315_B = 7 } E315;
]]

local function values (t)
  local out = {}
  for i = 1, #t do out[i] = tostring(t[i]) end
  return table.concat(out, ",")
end

-- Fixed and variable-length arrays.
local i32 = ffi.new("int32_t[5]", {1, 2, 3, 4, 5})
H.eq(values(ffi.array_totable(i32)), "1,2,3,4,5", "int32 full")
H.eq(values(ffi.array_totable(i32, 3)), "1,2,3", "int32 prefix")
H.eq(#ffi.array_totable(i32, 0), 0, "int32 empty prefix")

local f64 = ffi.new("double[?]", 4)
for i = 0, 3 do f64[i] = i + 0.5 end
H.eq(values(ffi.array_totable(f64)), "0.5,1.5,2.5,3.5", "double VLA")

local f32 = ffi.new("float[3]", {1.5, 2.5, 3.5})
H.eq(values(ffi.array_totable(f32)), "1.5,2.5,3.5", "float32")

local bools = ffi.new("_Bool[3]", {true, false, true})
local bt = ffi.array_totable(bools)
H.eq(bt[1], true, "bool 1")
H.eq(bt[2], false, "bool 2")
H.eq(bt[3], true, "bool 3")

local enums = ffi.new("E315[2]")
enums[0], enums[1] = 7, 1
H.eq(values(ffi.array_totable(enums)), "7,1", "enum")

-- 8-byte elements keep the cdata-scalar result of a normal FFI read.
local i64 = ffi.new("int64_t[2]", {1, -2})
local it = ffi.array_totable(i64)
H.eq(tonumber(it[1]), 1, "int64 1")
H.eq(tonumber(it[2]), -2, "int64 2")

-- Pointers need an explicit count; bounded arrays reject an oversized one.
local p = ffi.cast("int32_t *", i32)
H.eq(values(ffi.array_totable(p, 3)), "1,2,3", "pointer prefix")
H.eq(#ffi.array_totable(p, 0), 0, "pointer empty")

H.raises(function () ffi.array_totable(p) end, "count required")
H.raises(function () ffi.array_totable(i32, 6) end, "exceeds array length")
H.raises(function () ffi.array_totable(i32, -1) end, "non%-negative")
H.raises(function () ffi.array_totable(ffi.cast("int32_t *", 0), 1) end,
         "NULL pointer")
H.raises(function () ffi.array_totable(ffi.new("int32_t", 1)) end,
         "array or pointer")
local st = ffi.new("struct { int x; }[2]", {{x = 3}, {x = 4}})
local stt = ffi.array_totable(st)
H.eq(stt[1].x, 3, "aggregate table first")
H.eq(stt[2].x, 4, "aggregate table second")
H.raises(function ()
  ffi.array_totable(ffi.cast("int (*)(void)", 0), 1)
end, "function pointer")

-- Iterator: 1-based control, values in order, pointer and array forms.
local sum = 0
local seen = 0
for i, v in ffi.array_iter(i32) do
  seen = seen + 1
  H.eq(i, seen, "iterator index")
  sum = sum + v
end
H.eq(seen, 5, "iterator count")

-- The iterator is stateful when called directly, and two iterators over the
-- same array are independent.
local it1 = ffi.array_iter(i32)
local it2 = ffi.array_iter(i32)
local i1, v1 = it1()
local j1, w1 = it2()
H.eq(i1, 1, "manual iterator 1 index")
H.eq(v1, 1, "manual iterator 1 value")
H.eq(j1, 1, "manual iterator 2 index")
H.eq(w1, 1, "manual iterator 2 value")
local i2, v2 = it1()
H.eq(i2, 2, "manual iterator advances")
H.eq(v2, 2, "manual iterator second value")
for _ = 1, 3 do it1() end
H.eq(select("#", it1()), 0, "manual iterator exhausted")
H.eq(sum, 15, "iterator sum")

local psum = 0
for _, v in ffi.array_iter(p, 3) do psum = psum + v end
H.eq(psum, 6, "pointer iterator sum")

local fsum = 0.0
for _, v in ffi.array_iter(f64) do fsum = fsum + v end
H.eq(fsum, 8.0, "double iterator sum")

local empty = 0
for _ in ffi.array_iter(i32, 0) do empty = empty + 1 end
H.eq(empty, 0, "empty iterator")

-- Value-only iterator for the common `for v in ...` pattern.
local vsum = 0
for v in ffi.array_values(i32) do vsum = vsum + v end
H.eq(vsum, 15, "values sum")
local vptr = 0
for v in ffi.array_values(p, 3) do vptr = vptr + v end
H.eq(vptr, 6, "values pointer sum")
local vempty = 0
for _ in ffi.array_values(i32, 0) do vempty = vempty + 1 end
H.eq(vempty, 0, "values empty")
local vbool = 0
for _ in ffi.array_values(bools) do vbool = vbool + 1 end
H.eq(vbool, 3, "values keeps false")
local vit = ffi.array_values(i32)
H.eq(select("#", vit()), 1, "values one result")
for _ = 1, 4 do vit() end
H.eq(select("#", vit()), 0, "values exhausted")
H.raises(function () ffi.array_values(p) end, "count required")

-- Generic-for variable counts and results.
local v3a, v3b, v3c = 0, 0, 0
for a, b, c in ffi.array_values(i32) do
  v3a, v3b, v3c = v3a + a, v3b + (b or 0), v3c + (c or 0)
end
H.eq(v3a, 15, "values first var")
H.eq(v3b, 0, "values second var nil")
H.eq(v3c, 0, "values third var nil")

local i3a, i3b, i3c = 0, 0, 0
for a, b, c in ffi.array_iter(i32) do
  i3a, i3b, i3c = i3a + a, i3b + b, i3c + (c or 0)
end
H.eq(i3a, 15, "iter index sum")
H.eq(i3b, 15, "iter value sum")
H.eq(i3c, 0, "iter third var nil")

local idx_only = 0
for i in ffi.array_iter(i32) do idx_only = idx_only + i end
H.eq(idx_only, 15, "iter index-only")

local broke = 0
for v in ffi.array_values(i32) do
  broke = broke + 1
  if broke == 2 then break end
end
H.eq(broke, 2, "values break")

-- 8-byte elements fall back to the regular C call.
local i64sum = 0
for _, v in ffi.array_iter(i64) do i64sum = i64sum + tonumber(v) end
H.eq(i64sum, -1, "iter int64 fallback")
local i64vals = 0
for v in ffi.array_values(i64) do i64vals = i64vals + tonumber(v) end
H.eq(i64vals, -1, "values int64 fallback")
local i64idx = 0
for i in ffi.array_iter(i64) do i64idx = i64idx + i end
H.eq(i64idx, 3, "iter int64 index-only")

-- array_numbers converts 8-byte integers to Lua numbers, including the
-- unsigned >LUA_MAXINTEGER case, without materialising cdata.
local i64nums = 0
for v in ffi.array_numbers(i64) do i64nums = i64nums + v end
H.eq(i64nums, -1, "numbers int64")
local u64 = ffi.new("uint64_t[2]")
u64[0], u64[1] = 1, 2^63
local u64sum, u64count = 0, 0
for v in ffi.array_numbers(u64) do u64sum = u64sum + v; u64count = u64count + 1 end
H.eq(u64count, 2, "numbers uint64 count")
H.check(u64sum >= 2^63, "numbers uint64 large")
local nt = ffi.array_number_table(i64)
H.eq(#nt, 2, "number_table int64 length")
H.eq(nt[1], 1, "number_table int64 first")
H.eq(nt[2], -2, "number_table int64 second")
local unt = ffi.array_number_table(u64)
H.eq(#unt, 2, "number_table uint64 length")
H.check(unt[2] >= 2^63, "number_table uint64 large")
H.eq(#ffi.array_number_table(i32, 2), 2, "number_table prefix")
H.raises(function () ffi.array_number_table(bools) end, "not numeric")
H.eq(type(ffi.array_numbers(i32)), "function", "array_numbers returns iterator")

local enum_sum = 0
for _, v in ffi.array_iter(enums) do enum_sum = enum_sum + v end
H.eq(enum_sum, 8, "iter enum inline")
local enum_vals = 0
for v in ffi.array_values(enums) do enum_vals = enum_vals + v end
H.eq(enum_vals, 8, "values enum inline")

-- With a call hook active, the iterator call must still be visible.
local hook_calls = 0
debug.sethook(function (ev) if ev == "call" then hook_calls = hook_calls + 1 end end, "c")
local hooked_sum = 0
for v in ffi.array_values(i32) do hooked_sum = hooked_sum + v end
debug.sethook()
H.eq(hooked_sum, 15, "hooked values sum")
H.check(hook_calls > 0, "iterator call hook visible")

-- The iterator keeps the source array alive through its upvalue.
local kept
do
  local a = ffi.new("int32_t[3]", {2, 3, 4})
  kept = ffi.array_iter(a)
end
collectgarbage("collect")
local kept_sum = 0
for _, v in kept do kept_sum = kept_sum + v end
H.eq(kept_sum, 9, "iterator keeps source alive")

H.raises(function () ffi.array_iter(p) end, "count required")
H.raises(function () ffi.array_iter(i32, 6) end, "exceeds array length")
H.raises(function () ffi.array_iter(ffi.cast("int (*)(void)", 0), 1) end,
         "function pointer")

print("ffi/315_array_bulk ok")
