-- ffi/574_ffi_packed_callback_replace.lua -- replacing a packed callback
-- stored by C.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
struct F573P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct F573P, struct F573P, int));
int helper_call_cb573 (void);
]])

local function sum (a, b, k) return a.c + b.i + k end
local function prod (a, b, k) return a.c * b.i + k end

local first = ffi.callback("int (struct F573P, struct F573P, int)", sum)
local second = ffi.callback("int (struct F573P, struct F573P, int)", prod)

do
  lib.helper_set_cb573(first)
  H.eq(lib.helper_call_cb573(), 10, "first callback")
end

do
  lib.helper_set_cb573(second)
  H.eq(lib.helper_call_cb573(), 9, "second callback")
end

do
  lib.helper_set_cb573(first)
  H.eq(lib.helper_call_cb573(), 10, "restored callback")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  H.eq(type(first), "cdata", "callback cdata retained")
end

print("ffi/574_ffi_packed_callback_replace ok")
