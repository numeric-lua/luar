-- ffi/579_ffi_packed_set_c.lua -- set() updates the receiver used by C.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
struct F573P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct F573P, struct F573P, int));
int helper_call_cb573 (void);
]])

local cb = ffi.callback("int (struct F573P, struct F573P, int)",
                        function (a, b, k) return a.c + b.i + k end)
lib.helper_set_cb573(cb)

do
  H.eq(lib.helper_call_cb573(), 10, "initial receiver")
end

do
  cb:set(function (a, b, k) return a.i * b.c + k end)
  H.eq(lib.helper_call_cb573(), 11, "updated receiver")
end

do
  local p = ffi.new("struct F573P", {1, 2})
  H.eq(cb(p, p, 5), 7, "direct updated receiver")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  cb:free()
  H.raises(function () return cb(ffi.new("struct F573P", {1, 2}),
                                  ffi.new("struct F573P", {1, 2}), 0) end,
           "already freed")
end

print("ffi/579_ffi_packed_set_c ok")
