-- jit/569_j4_ffi_packed_pointer_field_c.lua -- packed pointer field.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/569_j4_ffi_packed_pointer_field_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/569_j4_ffi_packed_pointer_field_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J569 { void *p; } __attribute__((packed));
void *helper_j569_get (struct J569);
void helper_set_cb_j569 (void *(*)(struct J569));
unsigned long helper_call_cb_j569 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local s = ffi.new("struct J569")
s.p = ffi.cast("void *", 0x1234)

do
  H.eq(ffi.sizeof("struct J569"), 8, "packed pointer struct size")
  H.eq(ffi.alignof("struct J569"), 1, "packed pointer struct align")
  H.eq(tonumber(ffi.cast("uintptr_t", s.p)), 0x1234, "pointer field access")
  local r = lib.helper_j569_get(s)
  H.eq(tonumber(ffi.cast("uintptr_t", r)), 0x1234, "C packed pointer arg/ret")
end

local f = ffi.callback("void * (struct J569)", function (x) return x.p end)
lib.helper_set_cb_j569(f)

do
  local r = f(s)
  H.eq(tonumber(ffi.cast("uintptr_t", r)), 0x1234, "direct packed pointer callback")
end

do H.eq(lib.helper_call_cb_j569(), 0x1234, "C packed pointer callback") end

do
  local msg = "p569\0e"
  f:set(function () error(msg, 0) end)
  H.eq(f(s), nil, "direct packed pointer error nil")
  H.eq(lib.helper_call_cb_j569(), 0, "C packed pointer error NULL")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed pointer NUL length")
  H.eq(e, msg, "packed pointer NUL kept")
end

do
  f:set(function (x) return x.p end)
  H.eq(lib.helper_call_cb_j569(), 0x1234, "C packed pointer recovered")
  f:free()
  H.raises(function () return f(s) end, "already freed")
  H.eq(lib.helper_call_cb_j569(), 0, "C packed pointer tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/569_j4_ffi_packed_pointer_field_c ok")
