-- ffi/613_ffi_callback_after_c_error.lua -- a failed C call does not poison
-- callback context.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

local lib = S.helper()
pcall(ffi.cdef, [[
void helper_set_cb (int (*)(int));
int helper_call_cb (int);
int helper_sum4_538 (int, int, int, int);
]])

local f = ffi.callback("int (int)", function (x) return x + 1 end)
lib.helper_set_cb(f)

do
  local co = coroutine.create(function ()
    local ok = pcall(lib.helper_sum4_538, 1, 2)
    local r = lib.helper_call_cb(3)
    return ok, r
  end)
  local ok, pok, r = coroutine.resume(co)
  H.eq(ok, true, "resume")
  H.eq(pok, false, "bad C call fails")
  H.eq(r, 4, "callback after C error in same coroutine")
end

do
  H.eq(lib.helper_call_cb(5), 6, "main callback after coroutine error")
end

do
  H.eq(ffi.callback_error(), nil, "no callback error")
end

do
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g = ffi.callback("int (int)", function (x) return x * 2 end)
  H.eq(g(4), 8, "new callback")
  g:free()
end

print("ffi/613_ffi_callback_after_c_error ok")
