-- jit/450_j4_ffi_packed_recursive_active.lua -- packed recursive active guard.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/450_j4_ffi_packed_recursive_active: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/450_j4_ffi_packed_recursive_active: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J450P { char c; int i; } __attribute__((packed));
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J450P", {1, 2})
local q2 = ffi.new("struct J450P", {3, 4})
local mode = "sum"
local f
f = ffi.callback("int (struct J450P, struct J450P, int)", function (a, b, n)
  if n == 1 and mode == "inner_try" then
    local ok, msg = pcall(function () f:free() end)
    H.check(not ok and
            tostring(msg):find("cannot free callback while it is running",
                               1, true) ~= nil,
            "packed inner active free rejected")
  elseif n == 1 and mode == "outer_try" then
    f:free()
  end
  if n <= 0 then return 0 end
  return f(a, b, n - 1) + 1
end)

do
  H.eq(f(q1, q2, 3), 3, "packed recursive callback sums")
  H.eq(ffi.callback_error(), nil, "packed no error after recursion")
end

do
  mode = "inner_try"
  H.eq(f(q1, q2, 2), 2, "packed outer continues after rejected free")
  H.eq(ffi.callback_error(), nil, "packed inner pcall leaves no error")
end

do
  mode = "outer_try"
  H.eq(f(q1, q2, 2), 1, "packed inner active free contained; outer sees zero")
  local e = ffi.callback_error()
  H.check(e ~= nil and
          e:find("cannot free callback while it is running", 1, true) ~= nil,
          "packed recursion active free reported")
end

do
  mode = "sum"
  H.eq(f(q1, q2, 2), 2, "packed callback recovers after contained free")
  f:free()
  H.raises(function () return f(q1, q2, 1) end, "already freed")
end

do
  local g
  g = ffi.callback("int (struct J450P, struct J450P, int)",
                   function (a, b, n)
    if n == 0 then error("prec\0err", 0) end
    return g(a, b, n - 1)
  end)
  H.eq(g(q1, q2, 2), 0, "packed recursive NUL error contained")
  local e = ffi.callback_error()
  H.eq(#e, 8, "packed recursive NUL error length")
  H.eq(e, "prec\0err", "packed recursive NUL error kept")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/450_j4_ffi_packed_recursive_active ok")
