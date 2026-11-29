-- ffi/342_array_null_empty.lua -- empty ranges on NULL pointers must not do
-- pointer arithmetic or dereference.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

local p = ffi.cast("int *", 0)

H.eq(#ffi.array_totable(p, 0), 0, "totable null empty")
H.eq(#ffi.array_number_table(p, 0), 0, "number_table null empty")

local it = ffi.array_iter(p, 0)
H.eq(select("#", it()), 0, "iter null empty")
local vals = ffi.array_values(p, 0)
H.eq(select("#", vals()), 0, "values null empty")
local nums = ffi.array_numbers(p, 0)
H.eq(select("#", nums()), 0, "numbers null empty")

local cp = ffi.cast("char *", 0)
H.eq(ffi.array_string(cp, 0), "", "string null empty")
H.eq(ffi.array_cstring(cp, 0), "", "cstring null empty")

local a = ffi.new("int[2]", {1, 2})
H.eq(#ffi.array_totable(a, 0), 0, "array empty")
H.eq(select("#", ffi.array_iter(a, 0)()), 0, "array iter empty")
H.eq(ffi.array_string(ffi.new("char[2]"), 0), "", "char array empty")

-- Non-empty NULL pointers still fail.
H.raises(function () ffi.array_totable(p, 1) end, "NULL pointer")
H.raises(function () for _ in ffi.array_iter(p, 1) do end end, "NULL pointer")
H.raises(function () ffi.array_string(cp, 1) end, "NULL pointer")

print("ffi/342_array_null_empty ok")
