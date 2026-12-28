-- jit/486_j4_ffi_pragma_pack_callback.lua -- #pragma pack callback behavior.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/486_j4_ffi_pragma_pack_callback: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/486_j4_ffi_pragma_pack_callback: skipped (FFI unavailable)")
  return
end

local S = dofile("tests/ffi/support.lua")
local lib = S.helper()
ffi.cdef[[
#pragma pack(push, 1)
typedef struct { char c; int i; } J486P;
typedef struct { char c; double d; } J486F;
#pragma pack(pop)
void helper_set_cb573 (int (*)(J486P, J486P, int));
int helper_call_cb573 (void);
int abs (int);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
ffi.callback_error()

local q1 = ffi.new("J486P", {1, 2})
local q2 = ffi.new("J486P", {3, 4})
local f
f = ffi.callback("int (J486P, J486P, int)", function (a, b, k)
  return a.c + b.i + k
end)

do H.eq(f(q1, q2, 5), 10, "pragma packed direct callback") end
do
  lib.helper_set_cb573(f)
  H.eq(lib.helper_call_cb573(), 10, "pragma packed C callback")
end
f:free()

do
  local ok, err = pcall(ffi.callback,
                        "int (J486P, J486P, J486P, J486P)",
                        function () return 1 end)
  H.eq(ok, false, "pragma packed four args callback rejected")
  H.check(tostring(err):find("packed aggregate callback shape is not supported",
                             1, true) ~= nil,
          "pragma packed callback clear error")
end

do
  local fn = ffi.cast("int (*)(J486P, J486P, J486P, J486P)", ffi.C.abs)
  local ok, err = pcall(function () return fn(q1, q2, q1, q2) end)
  H.eq(ok, false, "pragma packed call rejected")
  H.check(tostring(err):find("packed aggregate call shape is not supported",
                             1, true) ~= nil,
          "pragma packed call clear error")
end

do
  local ok, err = pcall(ffi.callback, "int (J486F)", function () return 1 end)
  H.eq(ok, false, "pragma packed float callback rejected")
  H.check(tostring(err):find("must be passed by pointer",
                             1, true) ~= nil,
          "pragma packed float pointer hint")
end

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=0", "tint=0")
jit.on()
print("jit/486_j4_ffi_pragma_pack_callback ok")
