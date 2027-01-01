-- jit/568_j4_ffi_packed_bool_field_c.lua -- packed bool field.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/568_j4_ffi_packed_bool_field_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/568_j4_ffi_packed_bool_field_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J568B { bool b; } __attribute__((packed));
int helper_j568_flag (struct J568B);
void helper_set_cb_j568 (bool (*)(struct J568B));
int helper_call_cb_j568 (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local p = ffi.new("struct J568B")
p.b = true

do
  H.eq(ffi.sizeof("struct J568B"), 1, "packed bool field size")
  H.eq(ffi.alignof("struct J568B"), 1, "packed bool field align")
  H.eq(p.b, true, "packed bool field read")
  H.eq(lib.helper_j568_flag(p), 1, "C packed bool field arg")
end

local f = ffi.callback("bool (struct J568B)", function (x) return x.b end)
lib.helper_set_cb_j568(f)

do H.eq(f(p), 1, "direct packed bool field return numeric") end
do H.eq(lib.helper_call_cb_j568(1), 1, "C packed bool field true") end
do H.eq(lib.helper_call_cb_j568(0), 0, "C packed bool field false") end

do
  local msg = "b568\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j568(1), 0, "C packed bool field error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "packed bool field NUL length")
  H.eq(e, msg, "packed bool field NUL kept")
end

do
  f:set(function (x) return x.b end)
  H.eq(lib.helper_call_cb_j568(1), 1, "C packed bool field recovered")
  f:free()
  H.raises(function () return f(p) end, "already freed")
  H.eq(lib.helper_call_cb_j568(1), 0, "C packed bool field tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/568_j4_ffi_packed_bool_field_c ok")
