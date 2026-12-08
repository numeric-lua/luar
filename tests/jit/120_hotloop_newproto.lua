-- jit/120_hotloop_newproto.lua -- hotloop applies to Protos loaded afterwards.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/120_hotloop_newproto: skipped (no native target)")
  return
end

local src = "local s = 0 for i = 1, ... do s = s + i end return s"

jit.flush()
jit.opt.start("hotloop=0", "ir=1")
local disabled = assert(load(src))

do H.eq(disabled(5000), 12502500, "hotloop 0 result") end
do H.eq(jit.stats().ir_compiled, 0, "hotloop 0 blocks compilation") end

jit.opt.start("hotloop=1", "ir=1")
local enabled = assert(load(src))

do H.eq(enabled(5000), 12502500, "hotloop 1 result") end
do H.check(jit.stats().ir_compiled >= 1, "hotloop 1 compiles") end

do
  H.eq(disabled(1000), 500500, "disabled Proto still computes")
end

print("jit/120_hotloop_newproto ok")
