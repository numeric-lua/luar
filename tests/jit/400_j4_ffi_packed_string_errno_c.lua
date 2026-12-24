-- jit/400_j4_ffi_packed_string_errno_c.lua -- string callback errno via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/400_j4_ffi_packed_string_errno_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/400_j4_ffi_packed_string_errno_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J400P { char c; int i; } __attribute__((packed));
int helper_cb_j400 (const char * (*)(struct J400P, struct J400P, int));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local sp = ffi.cast("const char *", s)
local q1 = ffi.new("struct J400P", {1, 2})
local q2 = ffi.new("struct J400P", {1, 2})
local f = ffi.callback("const char * (struct J400P, struct J400P, int)", function ()
  ffi.errno(4004)
  return sp
end)

do H.eq(lib.helper_cb_j400(f), 4004, "errno from C-invoked string callback") end
do H.eq(ffi.callback_error(), nil, "no callback error") end

do
  f:set(function ()
    ffi.errno(5005)
    error("e400")
  end)
  H.eq(lib.helper_cb_j400(f), 5005, "errno retained on string callback error")
  H.check(ffi.callback_error():find("e400", 1, true) ~= nil, "error report")
end

do
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

do
  local g = ffi.callback("const char * (struct J400P, struct J400P, int)", function ()
    ffi.errno(6006)
    return sp
  end)
  H.eq(lib.helper_cb_j400(g), 6006, "new string callback errno via C")
  g:free()
  ffi.errno(0)
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/400_j4_ffi_packed_string_errno_c ok")
