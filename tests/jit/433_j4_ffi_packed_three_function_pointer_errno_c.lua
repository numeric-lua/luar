-- jit/433_j4_ffi_packed_three_function_pointer_errno_c.lua -- fnptr errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/433_j4_ffi_packed_three_function_pointer_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/433_j4_ffi_packed_three_function_pointer_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J433P { char c; int i; } __attribute__((packed));
int helper_cb_j433 (int (*(*)(struct J433P, struct J433P, struct J433P))(int));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local a = ffi.cast("int (*)(int)", ffi.C.abs)
local q1 = ffi.new("struct J433P", {1, 2})
local q2 = ffi.new("struct J433P", {3, 4})
local q3 = ffi.new("struct J433P", {5, 6})
local f = ffi.callback("int (* (struct J433P, struct J433P, struct J433P))(int)", function ()
  ffi.errno(2121)
  return a
end)

do H.eq(lib.helper_cb_j433(f), 2121, "errno from 3-packed fnptr callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(3232)
    error("e433")
  end)
  H.eq(lib.helper_cb_j433(f), 3232, "errno retained on 3-packed fnptr error")
  H.check(ffi.callback_error():find("e433", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
end

do
  local g = ffi.callback("int (* (struct J433P, struct J433P, struct J433P))(int)", function ()
    ffi.errno(4343)
    return a
  end)
  H.eq(lib.helper_cb_j433(g), 4343, "new 3-packed fnptr errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/433_j4_ffi_packed_three_function_pointer_errno_c ok")
