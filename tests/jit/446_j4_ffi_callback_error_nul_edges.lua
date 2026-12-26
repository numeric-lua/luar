-- jit/446_j4_ffi_callback_error_nul_edges.lua -- empty/NUL/GC error edges.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/446_j4_ffi_callback_error_nul_edges: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/446_j4_ffi_callback_error_nul_edges: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J446P { char c; int i; } __attribute__((packed));
int helper_cb_j395 (int (*)(struct J446P, struct J446P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J446P", {1, 2})
local q2 = ffi.new("struct J446P", {3, 4})
local f = ffi.callback("int (struct J446P, struct J446P, int)", function ()
  error("", 0)
end)

do
  H.eq(f(q1, q2, 5), 0, "empty error returns zero")
  H.eq(ffi.callback_error(), "", "empty error is empty string")
  H.eq(ffi.callback_error(), nil, "empty error consumed")
end

do
  f:set(function () error("\0", 0) end)
  lib.helper_cb_j395(f)
  local e = ffi.callback_error()
  H.eq(#e, 1, "single NUL length")
  H.eq(e, "\0", "single NUL kept")
end

do
  f:set(function () error("a\0\0b", 0) end)
  H.eq(f(q1, q2, 5), 0, "double NUL error returns zero")
  local e = ffi.callback_error()
  H.eq(#e, 4, "double NUL length")
  H.eq(e, "a\0\0b", "double NUL kept")
end

do
  local msg = string.rep("\0x", 64)
  f:set(function () error(msg, 0) end)
  H.eq(f(q1, q2, 5), 0, "GC error returns zero")
  collectgarbage("collect")
  local e = ffi.callback_error()
  H.eq(#e, 128, "GC NUL length")
  H.eq(e, msg, "GC NUL kept")
end

do
  local g = ffi.callback("int (struct J446P, struct J446P, int)", function ()
    error("g\0h", 0)
  end)
  lib.helper_cb_j395(g)
  g:free()
  collectgarbage("collect")
  local e = ffi.callback_error()
  H.eq(#e, 3, "freed callback NUL length")
  H.eq(e, "g\0h", "freed callback NUL kept")
end

f:free()
do
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/446_j4_ffi_callback_error_nul_edges ok")
