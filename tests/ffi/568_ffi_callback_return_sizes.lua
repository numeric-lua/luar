-- ffi/568_ffi_callback_return_sizes.lua -- aggregate callback returns by size.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F568_8 { int a; int b; };
struct F568_16 { int a; int b; int c; int d; };
struct F568_32 { int a; int b; int c; int d; int e; int f; int g; int h; };
struct F568_64 { int a; int b; int c; int d; int e; int f; int g; int h;
                 int i; int j; int k; int l; int m; int n; int o; int p; };
struct F568_Bad { int a; int b; int c; };
]]

local function make (name, value)
  return ffi.callback("struct " .. name .. " (void)", function ()
    return ffi.new("struct " .. name, value)
  end)
end

do
  local f = make("F568_8", {1, 2})
  local r = f()
  H.eq(r.a, 1, "8-byte return")
  H.eq(r.b, 2, "8-byte last")
end

do
  local f = make("F568_16", {1, 2, 3, 4})
  H.eq(f().d, 4, "16-byte return")
end

do
  local f = make("F568_32", {1, 2, 3, 4, 5, 6, 7, 8})
  H.eq(f().h, 8, "32-byte return")
end

do
  local vals = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
  local f = make("F568_64", vals)
  H.eq(f().p, 16, "64-byte return")
end

do
  ffi.callback_error()
  local f = ffi.callback("struct F568_8 (void)", function ()
    return ffi.new("struct F568_Bad", {1, 2, 3})
  end)
  local r = f()
  H.eq(r.a, 0, "incompatible aggregate zeroed")
  H.check(ffi.callback_error():find("incompatible aggregate", 1, true) ~= nil,
          "incompatible aggregate error")
end

print("ffi/568_ffi_callback_return_sizes ok")
