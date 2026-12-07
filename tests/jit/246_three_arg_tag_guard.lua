-- jit/246_three_arg_tag_guard.lua -- every three-argument leaf must guard
-- all three argument slots, not just the first two.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/246_three_arg_tag_guard: skipped (no native target)")
  return
end

local a, b = 2, 3
local function f (x, y, z) return x + y + z end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, a, b) end
  return s
end

jit.flush()
jit.off()
local want_int = loop(1000)
a, b = 2.5, 3.5
local want_float = loop(1000)
a, b = 2, 3
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop(1000), want_int, "integer args")
a, b = 2.5, 3.5
H.eq(loop(1000), want_float, "third-arg tag change")
H.check(math.type(loop(10)) == "float", "mixed result type")
a, b = 2, 3
H.eq(loop(1000), want_int, "integer args restored")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/246_three_arg_tag_guard ok")
