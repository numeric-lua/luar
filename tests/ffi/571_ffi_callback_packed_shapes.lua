-- ffi/571_ffi_callback_packed_shapes.lua -- packed callback shape support.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct __attribute__((packed)) F571P { char c; int i; };
]]

local p = ffi.new("struct F571P", {1, 2})

local function make (sig)
  return ffi.callback(sig, function () return ffi.new("struct F571P", {1, 2}) end)
end

do
  local f = make("struct F571P (void)")
  local r = f()
  H.eq(r.c, 1, "zero-arg packed return")
  H.eq(r.i, 2, "zero-arg packed return int")
end

do
  H.raises(function () make("struct F571P (int)") end,
           "packed aggregate callback shape is not supported")
end

do
  local f = make("struct F571P (struct F571P)")
  local r = f(p)
  H.eq(r.c, 1, "packed arg return")
  H.eq(r.i, 2, "packed arg return int")
end

do
  local f = make("struct F571P (int, struct F571P)")
  H.eq(f(0, p).i, 2, "scalar before packed")
end

do
  local f = make("struct F571P (struct F571P, struct F571P)")
  H.eq(f(p, p).c, 1, "two packed args")
end

print("ffi/571_ffi_callback_packed_shapes ok")
