-- jit/444_j4_ffi_callback_error_nul.lua -- embedded NUL in callback errors.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/444_j4_ffi_callback_error_nul: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/444_j4_ffi_callback_error_nul: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J444P { char c; int i; } __attribute__((packed));
int helper_cb_j395 (int (*)(struct J444P, struct J444P, int));
int helper_cb_j442 (int (*)(int, int, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local msg = "abc\0def"
local q1 = ffi.new("struct J444P", {1, 2})
local q2 = ffi.new("struct J444P", {3, 4})
local f = ffi.callback("int (struct J444P, struct J444P, int)", function ()
  error(msg, 0)
end)

do
  H.eq(f(q1, q2, 5), 0, "packed direct table error result")
  local e = ffi.callback_error()
  H.eq(#e, 7, "packed direct full length")
  H.eq(e, msg, "packed direct embedded NUL kept")
  H.eq(ffi.callback_error(), nil, "packed direct consumed")
end

do
  H.eq(lib.helper_cb_j395(f), 0, "packed C call result")
  local e = ffi.callback_error()
  H.eq(#e, 7, "packed C full length")
  H.eq(e, msg, "packed C embedded NUL kept")
end

local g = ffi.callback("int (int, int, int)", function ()
  error(msg, 0)
end)
do
  H.eq(g(1, 2, 3), 0, "scalar direct error result")
  local e = ffi.callback_error()
  H.eq(#e, 7, "scalar direct full length")
  H.eq(e, msg, "scalar direct embedded NUL kept")
end

do
  H.eq(lib.helper_cb_j442(g), 0, "scalar C call result")
  local e = ffi.callback_error()
  H.eq(#e, 7, "scalar C full length")
  H.eq(e, msg, "scalar C embedded NUL kept")
end

do
  local msg2 = "x\0y"
  g:set(function () error(msg2, 0) end)
  H.eq(g(1, 2, 3), 0, "set receiver error result")
  local e = ffi.callback_error()
  H.eq(#e, 3, "set receiver full length")
  H.eq(e, msg2, "set receiver embedded NUL kept")
end

f:free()
g:free()
do
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/444_j4_ffi_callback_error_nul ok")
