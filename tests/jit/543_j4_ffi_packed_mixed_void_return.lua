-- jit/543_j4_ffi_packed_mixed_void_return.lua -- mixed void return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/543_j4_ffi_packed_mixed_void_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/543_j4_ffi_packed_mixed_void_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J543P { char c; int i; } __attribute__((packed));
void helper_set_cb_j543 (void (*)(int, struct J543P));
void helper_call_cb_j543 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local count = 0
local sum = 0
local function make ()
  return function (k, p)
    count = count + 1
    sum = sum + k + p.c + p.i
  end
end

local p = ffi.new("struct J543P", { 1, 2 })
local f = ffi.callback("void (int, struct J543P)", make())
lib.helper_set_cb_j543(f)

do
  H.eq(f(10, p), nil, "direct mixed void return nil")
  H.eq(count, 1, "direct mixed void count")
  H.eq(sum, 13, "direct mixed void sum")
end

do
  lib.helper_call_cb_j543()
  H.eq(count, 2, "C mixed void count")
  H.eq(sum, 26, "C mixed void sum")
end

do
  local msg = "v543\0e"
  f:set(function () error(msg, 0) end)
  lib.helper_call_cb_j543()
  local e = ffi.callback_error()
  H.eq(#e, 6, "mixed void NUL length")
  H.eq(e, msg, "mixed void NUL kept")
  H.eq(count, 2, "mixed void error count")
end

do
  f:set(make())
  lib.helper_call_cb_j543()
  H.eq(count, 3, "C mixed void recovered count")
  H.eq(sum, 39, "C mixed void recovered sum")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  lib.helper_call_cb_j543()
  H.eq(count, 3, "C mixed void tombstone count")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/543_j4_ffi_packed_mixed_void_return ok")
