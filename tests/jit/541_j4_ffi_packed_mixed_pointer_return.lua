-- jit/541_j4_ffi_packed_mixed_pointer_return.lua -- mixed pointer scalar return.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/541_j4_ffi_packed_mixed_pointer_return: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/541_j4_ffi_packed_mixed_pointer_return: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J541P { char c; int i; } __attribute__((packed));
void helper_set_cb_j541 (void *(*)(int, struct J541P));
unsigned long helper_call_cb_j541 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function (k, p)
    return ffi.cast("void *", 0x1234)
  end
end

local p = ffi.new("struct J541P", { 1, 2 })
local f = ffi.callback("void * (int, struct J541P)", make())
lib.helper_set_cb_j541(f)

do
  local r = f(10, p)
  H.eq(tonumber(ffi.cast("uintptr_t", r)), 0x1234, "direct pointer return")
end

do H.eq(lib.helper_call_cb_j541(), 0x1234, "C pointer return") end

do
  local msg = "n541\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j541(), 0, "C pointer error NULL")
  local e = ffi.callback_error()
  H.eq(#e, 6, "pointer return NUL length")
  H.eq(e, msg, "pointer return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j541(), 0x1234, "C pointer return recovered")
  f:free()
  H.raises(function () return f(10, p) end, "already freed")
  H.eq(lib.helper_call_cb_j541(), 0, "C pointer return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/541_j4_ffi_packed_mixed_pointer_return ok")
