-- ffi/572_ffi_callback_packed_limits.lua -- packed callback arity limits.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct __attribute__((packed)) F572P { char c; int i; };
]]

local p = ffi.new("struct F572P", {1, 2})

local function make (sig)
  return ffi.callback(sig, function () return ffi.new("struct F572P", {1, 2}) end)
end

do
  local f = make("struct F572P (struct F572P, struct F572P, struct F572P)")
  H.eq(f(p, p, p).i, 2, "three packed args")
end

do
  H.raises(function ()
    make("struct F572P (struct F572P, struct F572P, struct F572P, struct F572P)")
  end, "not supported")
end

do
  local f = make("struct F572P (int, struct F572P)")
  local r = f(0, p)
  H.eq(r.c, 1, "one scalar plus packed")
  H.eq(r.i, 2, "one scalar plus packed int")
end

do
  local f = make("struct F572P (int, struct F572P, struct F572P)")
  local r = f(0, p, p)
  H.eq(r.c, 1, "one scalar plus two packed")
  H.eq(r.i, 2, "one scalar plus two packed int")
end

do
  local f = make("struct F572P (int, struct F572P, struct F572P, struct F572P)")
  local r = f(0, p, p, p)
  H.eq(r.c, 1, "one scalar plus three packed")
  H.eq(r.i, 2, "one scalar plus three packed int")
end

print("ffi/572_ffi_callback_packed_limits ok")
