-- ffi/573_ffi_packed_direct_limit.lua -- packed scalar-return callbacks
-- must be invoked through C, not directly from Lua.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
ffi.cdef[[
struct F573P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct F573P, struct F573P, int));
int helper_call_cb573 (void);
]]

local cb = ffi.callback("int (struct F573P, struct F573P, int)",
                        function (a, b, k) return a.c + b.i + k end)

do
  H.eq(type(cb), "cdata", "callback created")
end

do
  H.raises(function () return cb(ffi.new("struct F573P", {1, 2}),
                                  ffi.new("struct F573P", {3, 4}), 5) end,
           "not supported by value")
end

do
  lib.helper_set_cb573(cb)
  H.eq(lib.helper_call_cb573(), 10, "C invocation")
end

do
  local r = ffi.callback("struct F573P (struct F573P, struct F573P)",
                         function (a, b) return ffi.new("struct F573P", {a.c + b.c, a.i + b.i}) end)
  local p = r(ffi.new("struct F573P", {1, 2}), ffi.new("struct F573P", {3, 4}))
  H.eq(p.c, 4, "packed-return direct call char")
  H.eq(p.i, 6, "packed-return direct call int")
end

do
  H.eq(lib.helper_call_cb573(), 10, "C invocation repeat")
end

print("ffi/573_ffi_packed_direct_limit ok")
