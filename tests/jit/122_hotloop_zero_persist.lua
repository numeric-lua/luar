-- jit/122_hotloop_zero_persist.lua -- hotloop=0 stays attached to the Proto
-- across flush and option changes.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/122_hotloop_zero_persist: skipped (no native target)")
  return
end

local src = "local s = 0 for i = 1, ... do s = s + i end return s"

jit.flush()
jit.opt.start("hotloop=0", "ir=1")
local blocked = assert(load(src))

do H.eq(blocked(1000), 500500, "initial disabled call") end

do
  jit.flush()
  jit.opt.start("hotloop=1", "ir=1")
  H.eq(blocked(5000), 12502500, "disabled Proto after flush")
  H.eq(jit.stats().ir_compiled, 0, "disabled Proto stays blocked")
end

do
  local enabled = assert(load(src))
  H.eq(enabled(5000), 12502500, "new Proto enabled")
  H.check(jit.stats().ir_compiled >= 1, "new Proto compiled")
end

do
  H.eq(blocked(100), 5050, "disabled Proto still correct")
end

print("jit/122_hotloop_zero_persist ok")
