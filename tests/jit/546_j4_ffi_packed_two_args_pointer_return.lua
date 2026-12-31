-- jit/546_j4_ffi_packed_two_args_pointer_return.lua -- two packed ptr return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/546_j4_ffi_packed_two_args_pointer_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/546_j4_ffi_packed_two_args_pointer_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J546P { char c; int i; } __attribute__((packed));
void helper_set_cb_j546 (void *(*)(struct J546P, struct J546P));
unsigned long helper_call_cb_j546 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (a, b)
    return ffi.cast("void *", 0x1234)
  end
end

local a = ffi.new("struct J546P", { 1, 2 })
local b = ffi.new("struct J546P", { 3, 4 })
local f = ffi.callback("void * (struct J546P, struct J546P)", make())
lib.helper_set_cb_j546(f)

do
  local r = f(a, b)
  H.eq(tonumber(ffi.cast("uintptr_t", r)), 0x1234, "direct all-packed ptr return")
end

do H.eq(lib.helper_call_cb_j546(), 0x1234, "C all-packed ptr return") end

do
  local msg = "y546\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j546(), 0, "C all-packed ptr error NULL")
  local e = ffi.callback_error()
  H.eq(#e, 6, "all-packed ptr NUL length")
  H.eq(e, msg, "all-packed ptr NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j546(), 0x1234, "C all-packed ptr recovered")
  f:free()
  H.raises(function () return f(a, b) end, "already freed")
  H.eq(lib.helper_call_cb_j546(), 0, "C all-packed ptr tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/546_j4_ffi_packed_two_args_pointer_return ok")
