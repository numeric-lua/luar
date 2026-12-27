-- ffi/570_ffi_callback_packed.lua -- packed aggregates in callbacks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct __attribute__((packed)) F570P { char c; int i; };
struct F570N { char c; int i; };
]]

do
  local f = ffi.callback("struct F570P (struct F570P)", function (p)
    return ffi.new("struct F570P", {p.i, p.c})
  end)
  local r = f(ffi.new("struct F570P", {1, 2}))
  H.eq(r.c, 2, "packed return char")
  H.eq(r.i, 1, "packed return int")
end

do
  local f = ffi.callback("int (struct F570P *)", function (p)
    return p.c + p.i
  end)
  H.eq(f(ffi.new("struct F570P", {3, 4})), 7, "packed pointer")
end

do
  H.eq(ffi.sizeof("struct F570P"), 5, "packed size")
end

do
  local f = ffi.callback("struct F570N (struct F570N)", function (p)
    return ffi.new("struct F570N", {p.i, p.c})
  end)
  local r = f(ffi.new("struct F570N", {5, 6}))
  H.eq(r.c, 6, "normal return char")
  H.eq(r.i, 5, "normal return int")
end

do
  H.raises(function ()
    ffi.callback("struct F570P (void)", function ()
      return ffi.new("struct F570P", {1, 2})
    end)
  end, "packed aggregate callback shape is not supported")
end

print("ffi/570_ffi_callback_packed ok")
