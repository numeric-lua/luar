-- jit/102_opt_ir_toggle.lua -- ir=0/ir=1 transitions keep loops correct.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/102_opt_ir_toggle: skipped (no native target)")
  return
end

local function sum (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end

jit.flush()
jit.opt.start("hotloop=1", "ir=1")
jit.on()

do
  H.eq(sum(500), 125250, "ir on")
  H.check(jit.stats().ir_compiled >= 1, "ir compiled")
end

do
  jit.opt.start("ir=0")
  H.eq(sum(600), 180300, "ir off")
end

do
  jit.opt.start("ir=1")
  jit.flush(sum)
  H.eq(sum(700), 245350, "ir back on")
end

do
  jit.opt.start("hotloop=2")
  jit.flush()
  H.eq(sum(800), 320400, "hotloop changed")
end

do
  for n = 1, 20 do
    H.eq(sum(n), n * (n + 1) / 2, "ir repeat " .. n)
  end
end

print("jit/102_opt_ir_toggle ok")
