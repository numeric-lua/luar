-- jit/451_j4_ffi_packed_recursive_c_active.lua -- C-invoked recursive active.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/451_j4_ffi_packed_recursive_c_active: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/451_j4_ffi_packed_recursive_c_active: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
struct J451P { char c; int i; } __attribute__((packed));
int helper_cb_j451 (int (*)(struct J451P, struct J451P, int), int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("struct J451P", {1, 2})
local q2 = ffi.new("struct J451P", {3, 4})
local mode = "sum"
local f
f = ffi.callback("int (struct J451P, struct J451P, int)", function (a, b, n)
  if n == 1 and mode == "inner_try" then
    local ok, msg = pcall(function () f:free() end)
    H.check(not ok and
            tostring(msg):find("cannot free callback while it is running",
                               1, true) ~= nil,
            "C inner active free rejected")
  elseif n == 1 and mode == "outer_try" then
    f:free()
  end
  if n <= 0 then return 0 end
  return lib.helper_cb_j451(f, n - 1) + 1
end)

do
  H.eq(lib.helper_cb_j451(f, 3), 3, "C recursive active callback sums")
  H.eq(ffi.callback_error(), nil, "C no error after recursion")
end

do
  mode = "inner_try"
  H.eq(lib.helper_cb_j451(f, 2), 2, "C outer continues after rejected free")
  H.eq(ffi.callback_error(), nil, "C inner pcall leaves no error")
end

do
  mode = "outer_try"
  H.eq(lib.helper_cb_j451(f, 2), 1, "C inner active free contained; outer sees zero")
  local e = ffi.callback_error()
  H.check(e ~= nil and
          e:find("cannot free callback while it is running", 1, true) ~= nil,
          "C recursion active free reported")
end

do
  mode = "sum"
  H.eq(lib.helper_cb_j451(f, 2), 2, "C callback recovers after contained free")
  f:free()
  H.raises(function () return f(q1, q2, 1) end, "already freed")
end

do
  local g
  g = ffi.callback("int (struct J451P, struct J451P, int)",
                   function (a, b, n)
    if n == 0 then error("crec\0err", 0) end
    return lib.helper_cb_j451(g, n - 1)
  end)
  H.eq(lib.helper_cb_j451(g, 2), 0, "C recursive NUL error contained")
  local e = ffi.callback_error()
  H.eq(#e, 8, "C recursive NUL error length")
  H.eq(e, "crec\0err", "C recursive NUL error kept")
  g:free()
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/451_j4_ffi_packed_recursive_c_active ok")
