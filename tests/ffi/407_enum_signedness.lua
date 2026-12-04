-- tests/ffi/407_enum_signedness.lua -- signed and unsigned enum storage.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/407_enum_signedness: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local helper = S.helper()

ffi.cdef[[
enum Neg { NEG = -1, ZERO = 0, POS = 5 };
enum Big { BIG = 2147483648 };
enum Max { MAXV = 4294967295 };
enum HelperNeg { HELPER_NEG = -1, HELPER_POS = 7 };
enum HelperNeg helper_neg_enum (enum HelperNeg e);
]]

H.eq(tonumber(ffi.new("enum Neg", -1)), -1)
H.eq(tonumber(ffi.cast("enum Neg", 4294967295)), -1)
H.eq(tonumber(ffi.cast("int", ffi.new("enum Neg", -1))), -1)
H.eq(tonumber(ffi.new("enum Big", 2147483648)), 2147483648)
H.eq(tonumber(ffi.new("enum Max", 4294967295)), 4294967295)
H.eq(ffi.sizeof("enum Neg"), 4)
H.eq(ffi.C.NEG, -1)
H.eq(ffi.C.BIG, 2147483648)

H.eq(tonumber(helper.helper_neg_enum(ffi.new("enum HelperNeg", 5))), 3)
H.eq(tonumber(helper.helper_neg_enum(ffi.new("enum HelperNeg", -1))), -3)

local array = ffi.new("enum Neg[3]")
array[0] = -1
array[1] = 0
array[2] = 5
H.eq(tonumber(array[0]), -1)
H.eq(tonumber(array[1]), 0)
H.eq(tonumber(array[2]), 5)

-- Signed enum array reads keep the cdata intrinsic: the trace helper now
-- sign-extends according to the enum's C signedness.
if jit and jit.status() ~= false then
  jit.opt.start("ir=0", "tint=1")
  local function total (a, n)
    local s = 0
    for index = 0, n - 1 do s = s + a[index] end
    return s
  end
  local big = ffi.new("enum Neg[300]")
  local expected = 0
  for index = 0, 299 do
    local value = (index % 3 == 0) and -1 or ((index % 3 == 1) and 0 or 5)
    big[index] = value
    expected = expected + value
  end
  jit.flush()
  jit.off()
  local want = total(big, 300)
  H.eq(want, expected)
  jit.flush()
  jit.on()
  local before = jit.stats().tint_hits
  local got = total(big, 300)
  H.eq(got, want)
  H.check(jit.stats().tint_hits - before > 0,
          "signed enum sum must use a cdata intrinsic")

  local function fill (a, n, value)
    for index = 0, n - 1 do a[index] = value end
  end
  for _, value in ipairs({-1, 4294967295, 7, -8}) do
    local stored = tonumber(ffi.new("enum Neg", value))
    jit.flush()
    jit.off()
    local reference = ffi.new("enum Neg[300]")
    fill(reference, 300, value)
    local want = total(reference, 300)
    H.eq(want, stored * 300)
    jit.flush()
    jit.on()
    local traced = ffi.new("enum Neg[300]")
    fill(traced, 300, value)
    H.eq(total(traced, 300), want, "signed enum fill " .. tostring(value))
  end
  jit.flush()
end

H.raises(function () return ffi.new("enum Neg", "x") end, "convert")

print("ffi/407_enum_signedness ok")
