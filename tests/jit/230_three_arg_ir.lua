-- jit/230_three_arg_ir.lua -- all nine three-argument integer leaf shapes.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/230_three_arg_ir: skipped (no native target)")
  return
end

local function loop (f, n)
  local s = 0
  for i = 1, n do s = s + f(i, 2, 3) end
  return s
end

local bodies = {
  "x+y+z", "x+y-z", "x+y*z",
  "x-y+z", "x-y-z", "x-y*z",
  "x*y+z", "x*y-z", "x*y*z",
}
local funcs = {}
for i, body in ipairs(bodies) do
  funcs[i] = assert(load("return function (x, y, z) return " .. body .. " end"))()
end

jit.flush()
jit.off()
local want = {}
for i, f in ipairs(funcs) do want[i] = loop(f, 1000) end
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before = jit.stats().ir_executed
for i, f in ipairs(funcs) do
  H.eq(loop(f, 1000), want[i], bodies[i])
end
H.check(jit.stats().ir_executed >= before + 9,
        "three-argument leaf traces did not all execute")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/230_three_arg_ir ok")
