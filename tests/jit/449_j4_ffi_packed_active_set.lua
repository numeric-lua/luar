-- jit/449_j4_ffi_packed_active_set.lua -- packed callback cb:set while active.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/449_j4_ffi_packed_active_set: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/449_j4_ffi_packed_active_set: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J449P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J449P", {1, 2})
local q2 = ffi.new("struct J449P", {3, 4})
local f
f = ffi.callback("int (struct J449P, struct J449P, int)", function ()
  f:set(function (a, b, k) return a.c + b.i + k + 100 end)
  return 10
end)

do H.eq(f(q1, q2, 5), 10, "packed active receiver finishes old function") end
do H.eq(f(q1, q2, 5), 110, "packed next call uses new receiver") end
do H.eq(f(q1, q2, 5), 110, "packed new receiver persists") end

do
  local msg = "pack\0set"
  f:set(function ()
    f:set(function () error(msg, 0) end)
    return 1
  end)
  H.eq(f(q1, q2, 5), 1, "packed active set before error")
  H.eq(f(q1, q2, 5), 0, "packed erroring receiver contained")
  local e = ffi.callback_error()
  H.eq(#e, 8, "packed active set NUL length")
  H.eq(e, msg, "packed active set NUL kept")
  H.eq(ffi.callback_error(), nil, "packed active set error consumed")
end

do
  local okmsg
  f:set(function (a, b, k)
    if k == 1 then
      local ok, msg = pcall(f.set, f, 123)
      H.eq(ok, false, "packed non-function set rejected")
      okmsg = tostring(msg)
      return 5
    end
    return a.c + b.i + k
  end)
  H.eq(f(q1, q2, 1), 5, "packed receiver survives rejected active set")
  H.check(okmsg:find("function expected", 1, true) ~= nil,
          "packed non-function set error")
  H.eq(f(q1, q2, 5), 10, "packed receiver retained after rejected set")
end

do
  f:set(function ()
    f:set(function () return 9 end)
    return 1
  end)
  H.eq(f(q1, q2, 5), 1, "packed active set before free")
  H.eq(f(q1, q2, 5), 9, "packed replacement before free")
  f:free()
  H.raises(function () return f(q1, q2, 5) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/449_j4_ffi_packed_active_set ok")
