-- jit/103_opt_errors.lua -- invalid jit.opt.start options do not break JIT.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/103_opt_errors: skipped (no native target)")
  return
end

do
  H.raises(function () jit.opt.start("bogus=1") end, "unknown option")
end

do
  H.raises(function () jit.opt.start("hotloop=x") end, "invalid value")
end

do
  H.raises(function () jit.opt.start("ir=2") end, "invalid value")
end

do
  jit.opt.start("hotloop=1", "ir=1")
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + i end
    return s
  end
  H.eq(sum(1000), 500500, "JIT after option errors")
end

do
  H.eq(jit.status(), true, "status after option errors")
end

print("jit/103_opt_errors ok")
