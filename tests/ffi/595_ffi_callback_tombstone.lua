-- ffi/595_ffi_callback_tombstone.lua -- retired callbacks return zero from C.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
struct F573P { char c; int i; } __attribute__((packed));
void helper_set_cb573 (int (*)(struct F573P, struct F573P, int));
int helper_call_cb573 (void);
]])

ffi.cdef[[
struct F595P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F595P", {1, 2})

do
  local f = ffi.callback("int (int)", function (x) return x end)
  local cf = ffi.cast("int (*)(int)", f)
  f:free()
  H.eq(cf(3), 0, "scalar tombstone")
end

do
  local q = ffi.new("struct F573P", {1, 2})
  local f = ffi.callback("int (struct F573P, struct F573P, int)",
                         function (a, b, n) return a.c + b.i + n end)
  lib.helper_set_cb573(f)
  f:free()
  H.eq(lib.helper_call_cb573(), 0, "packed scalar tombstone")
end

do
  local f = ffi.callback("struct F595P (struct F595P)",
                         function (v) return v end)
  local cf = ffi.cast("struct F595P (*)(struct F595P)", f)
  f:free()
  local r = cf(p)
  H.eq(r.c, 0, "struct tombstone c")
  H.eq(r.i, 0, "struct tombstone i")
end

do
  local f = ffi.callback("int * (int)", function () return nil end)
  local cf = ffi.cast("int * (*)(int)", f)
  f:free()
  H.eq(cf(1), nil, "pointer tombstone")
end

do
  local f = ffi.callback("int (int)", function (x) return x end)
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

print("ffi/595_ffi_callback_tombstone ok")
