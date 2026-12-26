-- jit/448_j4_ffi_callback_active_set.lua -- cb:set while callback is active.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/448_j4_ffi_callback_active_set: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/448_j4_ffi_callback_active_set: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local f
f = ffi.callback("int (int)", function (x)
  f:set(function (y) return y + 100 end)
  return 10
end)

do H.eq(f(1), 10, "active receiver finishes with old function") end
do H.eq(f(2), 102, "next call uses new receiver") end
do H.eq(f(2), 102, "new receiver persists") end

do
  local msg = "set\0err"
  f:set(function (x)
    f:set(function () error(msg, 0) end)
    return 1
  end)
  H.eq(f(1), 1, "active set to erroring receiver returns old result")
  H.eq(f(0), 0, "new erroring receiver contained")
  local e = ffi.callback_error()
  H.eq(#e, 7, "active set NUL length")
  H.eq(e, msg, "active set NUL kept")
  H.eq(ffi.callback_error(), nil, "active set error consumed")
end

do
  local okmsg
  f:set(function (x)
    if x == 1 then
      local ok, msg = pcall(f.set, f, 123)
      H.eq(ok, false, "non-function set rejected")
      okmsg = tostring(msg)
      return 5
    end
    return x + 1
  end)
  H.eq(f(1), 5, "receiver survives rejected active set")
  H.check(okmsg:find("function expected", 1, true) ~= nil,
          "non-function set error")
  H.eq(f(2), 3, "receiver retained after rejected active set")
end

do
  f:set(function (x)
    if x == 1 then
      f:set(function () return 9 end)
      return 1
    end
    return x
  end)
  H.eq(f(1), 1, "active set before free")
  H.eq(f(0), 9, "replacement before free")
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/448_j4_ffi_callback_active_set ok")
