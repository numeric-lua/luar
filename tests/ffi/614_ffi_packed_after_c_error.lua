-- ffi/614_ffi_packed_after_c_error.lua -- direct packed callbacks after a
-- failed C call.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
struct F614P { char c; int i; } __attribute__((packed));
int helper_sum4_538 (int, int, int, int);
]])

local p = ffi.new("struct F614P", {1, 2})
local f = ffi.callback("int (struct F614P, int)",
                       function (v, n) return v.c + v.i + n end)

do
  local co = coroutine.create(function ()
    local ok = pcall(lib.helper_sum4_538, 1)
    return ok, f(p, 3)
  end)
  local ok, pok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(pok, false, "bad C call fails")
  H.eq(r, 6, "direct packed callback after C error")
end

do H.eq(f(p, 0), 3, "main direct callback") end

do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:free()
  H.raises(function () return f(p, 1) end, "already freed")
end

do
  local g = ffi.callback("int (struct F614P)", function (v) return v.i end)
  H.eq(g(p), 2, "new packed callback")
  g:free()
end

print("ffi/614_ffi_packed_after_c_error ok")
