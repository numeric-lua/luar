-- jit/447_j4_ffi_callback_recursive_active.lua -- recursive callback active guard.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/447_j4_ffi_callback_recursive_active: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/447_j4_ffi_callback_recursive_active: skipped (FFI unavailable)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local mode = "sum"
local f
f = ffi.callback("int (int)", function (n)
  if n == 1 and mode == "inner_try" then
    local ok, msg = pcall(function () f:free() end)
    H.check(not ok and
            tostring(msg):find("cannot free callback while it is running",
                               1, true) ~= nil,
            "inner active free rejected")
  elseif n == 1 and mode == "outer_try" then
    f:free()
  end
  if n <= 0 then return 0 end
  return f(n - 1) + 1
end)

do
  H.eq(f(3), 3, "recursive active callback sums")
  H.eq(ffi.callback_error(), nil, "no error after recursion")
end

do
  mode = "inner_try"
  H.eq(f(2), 2, "outer continues after inner rejected free")
  H.eq(ffi.callback_error(), nil, "inner pcall leaves no callback error")
end

do
  mode = "outer_try"
  H.eq(f(2), 1, "inner active free contained; outer sees zero")
  local e = ffi.callback_error()
  H.check(e ~= nil and
          e:find("cannot free callback while it is running", 1, true) ~= nil,
          "inner recursion active free reported")
end

do
  mode = "sum"
  H.eq(f(2), 2, "callback recovers after contained active free")
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

do
  local g
  g = ffi.callback("int (int)", function (n)
    if n == 0 then error("rec\0err", 0) end
    return g(n - 1)
  end)
  H.eq(g(2), 0, "recursive NUL error contained")
  local e = ffi.callback_error()
  H.eq(#e, 7, "recursive NUL error length")
  H.eq(e, "rec\0err", "recursive NUL error kept")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/447_j4_ffi_callback_recursive_active ok")
