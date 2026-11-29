-- ffi/319_ffi_type_tonumber.lua -- the FFI type()/tonumber() wrappers keep
-- their semantics while the builtin fast paths are active.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

ffi.cdef[[typedef struct { int x; } S319;]]

-- type() covers every standard Lua type plus cdata.
H.eq(type(1), "number", "number")
H.eq(type(1.5), "number", "float number")
H.eq(type("x"), "string", "string")
H.eq(type({}), "table", "table")
H.eq(type(nil), "nil", "nil")
H.eq(type(print), "function", "function")
H.eq(type(io.stdout), "userdata", "userdata")
H.eq(type(coroutine.running()), "thread", "thread")
H.eq(type(ffi.new("int", 1)), "cdata", "cdata")
H.eq(type(ffi.typeof("int")), "cdata", "ctype")
H.raises(function () return type() end, "value expected")

-- Replacing the global after FFI takes over completely; restoring the
-- builtin reports cdata again (the builtin itself has the FFI hook).
local saved_type = type
type = function () return "custom" end
H.eq(type(1), "custom", "post-FFI override number")
H.eq(type(ffi.new("int", 1)), "custom", "post-FFI override cdata")
type = saved_type
H.eq(type(ffi.new("int", 1)), "cdata", "restored builtin cdata")

-- tonumber() builtin semantics for one argument.
H.eq(tonumber(1), 1, "integer")
H.eq(tonumber(1.5), 1.5, "float")
H.eq(tonumber("12"), 12, "decimal string")
H.eq(tonumber(" 3.5 "), 3.5, "spaced string")
H.eq(tonumber("0x10"), 16, "hex string")
H.eq(tonumber("1e3"), 1000.0, "exponent string")
H.eq(tonumber("abc"), nil, "invalid string")
H.eq(tonumber(""), nil, "empty string")
H.eq(tonumber("1\0"), nil, "embedded NUL")
H.eq(tonumber("1  a"), nil, "trailing garbage")
H.eq(tonumber(nil), nil, "nil")
H.eq(tonumber(true), nil, "boolean")
H.eq(tonumber({}), nil, "table")

-- The base argument and extra arguments keep the original path.
H.eq(tonumber("10", 2), 2, "base 2")
H.eq(tonumber("ff", 16), 255, "base 16")
H.eq(tonumber("z", 36), 35, "base 36")
H.eq(tonumber("10", 10, 99), 10, "extra argument")
H.raises(function () return tonumber() end, "value expected")

-- Numeric cdata still converts through the FFI wrapper.
H.eq(tonumber(ffi.new("int", 7)), 7, "int cdata")
H.eq(tonumber(ffi.new("double", 2.5)), 2.5, "double cdata")
H.eq(tonumber(ffi.new("int64_t", -3)), -3, "int64 cdata")
H.eq(tonumber(ffi.new("uint64_t", 2^63)) > 0, true, "uint64 cdata")
H.eq(tonumber(ffi.new("_Bool", true)), 1, "bool cdata")

print("ffi/319_ffi_type_tonumber ok")
