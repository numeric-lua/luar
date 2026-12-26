-- jit/452_j4_ffi_packed_recursive_c_set.lua -- active set through C callback.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/452_j4_ffi_packed_recursive_c_set: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/452_j4_ffi_packed_recursive_c_set: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J452P { char c; int i; } __attribute__((packed));
int helper_cb_j451 (int (*)(struct J452P, struct J452P, int), int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J452P", {1, 2})
local q2 = ffi.new("struct J452P", {3, 4})
local f
f = ffi.callback("int (struct J452P, struct J452P, int)", function (a, b, k)
  f:set(function (x, y, z) return x.c + y.i + z + 50 end)
  return 10
end)

do H.eq(lib.helper_cb_j451(f, 5), 10, "C active receiver finishes old function") end
do H.eq(lib.helper_cb_j451(f, 5), 60, "C next call uses new receiver") end
do H.eq(lib.helper_cb_j451(f, 5), 60, "C new receiver persists") end

do
  local msg = "cset\0err"
  f:set(function ()
    f:set(function () error(msg, 0) end)
    return 1
  end)
  H.eq(lib.helper_cb_j451(f, 5), 1, "C active set before error")
  H.eq(lib.helper_cb_j451(f, 5), 0, "C erroring receiver contained")
  local e = ffi.callback_error()
  H.eq(#e, 8, "C active set NUL length")
  H.eq(e, msg, "C active set NUL kept")
  H.eq(ffi.callback_error(), nil, "C active set error consumed")
end

do
  local okmsg
  f:set(function (a, b, k)
    if k == 1 then
      local ok, msg = pcall(f.set, f, 123)
      H.eq(ok, false, "C non-function set rejected")
      okmsg = tostring(msg)
      return 5
    end
    return a.c + b.i + k
  end)
  H.eq(lib.helper_cb_j451(f, 1), 5, "C receiver survives rejected active set")
  H.check(okmsg:find("function expected", 1, true) ~= nil,
          "C non-function set error")
  H.eq(lib.helper_cb_j451(f, 5), 10, "C receiver retained after rejected set")
end

do
  f:set(function ()
    f:set(function (x, y, z) return x.c + y.i + z end)
    return 1
  end)
  H.eq(lib.helper_cb_j451(f, 5), 1, "C active set before replacement")
  H.eq(lib.helper_cb_j451(f, 5), 10, "C replacement before free")
  f:free()
  H.eq(lib.helper_cb_j451(f, 5), 0, "C tombstone returns zero")
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/452_j4_ffi_packed_recursive_c_set ok")
