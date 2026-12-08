-- jit/113_opt_partial.lua -- multi-argument jit.opt.start failures.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/113_opt_partial: skipped (no native target)")
  return
end

do H.eq(pcall(jit.opt.start), true, "no arguments") end
do H.eq(pcall(jit.opt.start, "hotloop=5"), true, "single option") end

do
  H.raises(function ()
    jit.opt.start("hotloop=5", "bogus=1")
  end, "unknown option")
end

do
  H.raises(function ()
    jit.opt.start("hotloop=5", "ir=2")
  end, "invalid value")
end

do
  H.eq(pcall(jit.opt.start, "hotloop=1", "ir=1"), true, "recovery")
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + i end
    return s
  end
  H.eq(sum(1000), 500500, "loop after option errors")
end

print("jit/113_opt_partial ok")
