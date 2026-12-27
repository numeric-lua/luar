-- jit/478_j4_ffi_packed_aggregate_edges.lua -- packed size/float error edges.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/478_j4_ffi_packed_aggregate_edges: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/478_j4_ffi_packed_aggregate_edges: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
struct J478Big { char c; char pad[20]; int i; } __attribute__((packed));
struct J478F { char c; double d; } __attribute__((packed));
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

do
  local ok, err = pcall(ffi.callback,
                        "int (struct J478Big)", function () return 1 end)
  H.eq(ok, false, "large packed arg callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "large packed arg clear callback error")
end

do
  local ok, err = pcall(ffi.callback,
                        "struct J478Big (void)", function () end)
  H.eq(ok, false, "large packed return callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "large packed return clear callback error")
end

do
  local ok, err = pcall(ffi.callback,
                        "int (struct J478F)", function () return 1 end)
  H.eq(ok, false, "packed float callback rejected")
  H.check(tostring(err):find("must be passed by pointer",
                             1, true) ~= nil,
          "packed float callback pointer hint")
end

do
  local fn = ffi.cast("int (*)(struct J478F)", ffi.C.abs)
  local ok, err = pcall(function ()
    return fn(ffi.new("struct J478F", {1, 2.5}))
  end)
  H.eq(ok, false, "packed float call rejected")
  H.check(tostring(err):find("must be passed by pointer",
                             1, true) ~= nil,
          "packed float call pointer hint")
end

do
  local f = ffi.callback("int (int)", function (x) return x + 1 end)
  H.eq(f(1), 2, "valid callback after packed errors")
  H.eq(ffi.callback_error(), nil, "no callback error")
  f:free()
  H.raises(function () return f(1) end, "already freed")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/478_j4_ffi_packed_aggregate_edges ok")
