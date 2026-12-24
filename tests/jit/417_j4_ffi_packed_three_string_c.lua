-- jit/417_j4_ffi_packed_three_string_c.lua -- 3 packed string callback via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/417_j4_ffi_packed_three_string_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/417_j4_ffi_packed_three_string_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J417P { char c; int i; } __attribute__((packed));
void helper_set_cb_j417 (const char * (*)(struct J417P, struct J417P, struct J417P));
int helper_call_cb_j417 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("char[4]", "abc")
local sp = ffi.cast("const char *", s)
local q1 = ffi.new("struct J417P", {1, 2})
local q2 = ffi.new("struct J417P", {3, 4})
local q3 = ffi.new("struct J417P", {5, 6})
local f
f = ffi.callback("const char * (struct J417P, struct J417P, struct J417P)", function ()
  f:free()
  return sp
end)

do
  lib.helper_set_cb_j417(f)
  H.eq(lib.helper_call_cb_j417(), 0, "self-free C call returns NULL")
end

do
  H.check(ffi.callback_error():find("cannot free callback while it is running",
                                    1, true) ~= nil,
          "self-free rejected while active")
end

do
  f:set(function () return sp end)
  H.eq(lib.helper_call_cb_j417(), 1, "recovered 3-packed string in C")
end

do
  f:free()
  H.raises(function () return f(q1, q2, q3) end, "already freed")
  H.eq(lib.helper_call_cb_j417(), 0, "C-held callback tombstone returns NULL")
  local g = ffi.callback("const char * (struct J417P, struct J417P, struct J417P)",
                         function () return sp end)
  lib.helper_set_cb_j417(g)
  H.eq(lib.helper_call_cb_j417(), 1, "replacement 3-packed string in C")
  g:free()
  H.eq(lib.helper_call_cb_j417(), 0, "replacement tombstone returns NULL")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/417_j4_ffi_packed_three_string_c ok")
