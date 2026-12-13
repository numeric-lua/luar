-- ffi/597_ffi_callback_tombstone_scalars.lua -- retired scalar returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local function retired (sig, fn, cast)
  local f = ffi.callback(sig, fn)
  local cf = ffi.cast(cast, f)
  f:free()
  return cf
end

do
  local cf = retired("int (int)", function (x) return x end, "int (*)(int)")
  H.eq(cf(3), 0, "int tombstone")
end

do
  local cf = retired("double (double)", function (x) return x end,
                     "double (*)(double)")
  H.eq(cf(1.5), 0.0, "double tombstone")
end

do
  local cf = retired("float (float)", function (x) return x end,
                     "float (*)(float)")
  H.eq(cf(1.5), 0.0, "float tombstone")
end

do
  local cf = retired("_Bool (int)", function (x) return x ~= 0 end,
                     "_Bool (*)(int)")
  H.eq(cf(1), false, "bool tombstone")
end

do
  local cf = retired("int * (int)", function () return nil end,
                     "int * (*)(int)")
  H.eq(cf(1), nil, "pointer tombstone")
end

print("ffi/597_ffi_callback_tombstone_scalars ok")
