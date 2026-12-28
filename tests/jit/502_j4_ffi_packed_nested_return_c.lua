-- jit/502_j4_ffi_packed_nested_return_c.lua -- nested packed struct return via C.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/502_j4_ffi_packed_nested_return_c: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/502_j4_ffi_packed_nested_return_c: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J502I { char c; int i; } __attribute__((packed));
struct J502O { struct J502I a; struct J502I b; } __attribute__((packed));
void helper_set_cb_j502 (struct J502O (*)(struct J502I));
int helper_call_cb_j502 (void);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local function make ()
  return function ()
    local o = ffi.new("struct J502O")
    o.a.c = 1; o.a.i = 2
    o.b.c = 3; o.b.i = 4
    return o
  end
end

local f = ffi.callback("struct J502O (struct J502I)", make())
lib.helper_set_cb_j502(f)

do
  local q = ffi.new("struct J502I", { 1, 2 })
  local r = f(q)
  H.eq(r.a.c, 1, "direct nested packed return a.c")
  H.eq(r.b.i, 4, "direct nested packed return b.i")
end

do H.eq(lib.helper_call_cb_j502(), 10, "C nested packed return") end

do
  local msg = "r502\0e"
  f:set(function () error(msg, 0) end)
  H.eq(lib.helper_call_cb_j502(), 0, "C nested packed return error zeroes")
  local e = ffi.callback_error()
  H.eq(#e, 6, "nested packed return NUL length")
  H.eq(e, msg, "nested packed return NUL kept")
end

do
  f:set(make())
  H.eq(lib.helper_call_cb_j502(), 10, "C nested packed return recovered")
end

do
  f:free()
  local q = ffi.new("struct J502I", { 1, 2 })
  H.raises(function () return f(q) end, "already freed")
  H.eq(lib.helper_call_cb_j502(), 0, "C nested packed return tombstone")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/502_j4_ffi_packed_nested_return_c ok")
