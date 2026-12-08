-- jit/121_hotloop_existing.lua -- hotloop changes only affect new Protos.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/121_hotloop_existing: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("hotloop=1", "ir=1")

local function old (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end

do
  H.eq(old(100), 5050, "old Proto initial")
  H.check(jit.stats().ir_compiled >= 1, "old Proto compiled")
end

jit.flush()
jit.opt.start("hotloop=0", "ir=1")

do
  H.eq(old(1000), 500500, "old Proto after hotloop 0")
  H.check(jit.stats().ir_compiled >= 1, "old Proto keeps old limit")
end

local src = "local s = 0 for i = 1, ... do s = s + i end return s"
local blocked = assert(load(src))

do
  jit.flush()
  H.eq(blocked(1000), 500500, "new Proto with hotloop 0")
  H.eq(jit.stats().ir_compiled, 0, "new Proto blocked")
end

do
  jit.opt.start("hotloop=1", "ir=1")
  local enabled = assert(load(src))
  jit.flush()
  H.eq(enabled(1000), 500500, "new Proto with hotloop 1")
  H.check(jit.stats().ir_compiled >= 1, "new Proto compiled")
end

print("jit/121_hotloop_existing ok")
