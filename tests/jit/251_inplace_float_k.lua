-- jit/251_inplace_float_k.lua -- in-place int->float updates must not be
-- miscompiled by the float-K path.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/251_inplace_float_k: skipped (no native target)")
  return
end

local function f (n)
  local x = 1
  local s = 0
  for _ = 1, n do
    x = x + 0.5
    s = s + x
  end
  return s, math.type(x)
end

jit.flush()
jit.off()
local wi, ti = f(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local gi, gt = f(1000)
H.eq(gi, wi, "in-place value")
H.eq(gt, ti, "in-place type")
H.eq(gt, "float", "x must become float")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/251_inplace_float_k ok")
