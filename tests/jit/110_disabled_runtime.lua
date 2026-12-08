-- jit/110_disabled_runtime.lua -- the JIT control surface in a JIT=0 build.
local H = dofile("tests/helpers.lua")

if jit.status() == true then
  print("jit/110_disabled_runtime: skipped (native target available)")
  return
end

do H.eq(jit.status(), false, "status disabled") end

do
  jit.on()
  H.eq(jit.status(), false, "on does not enable")
end

do
  jit.off()
  H.eq(jit.status(), false, "off stays disabled")
end

do
  H.eq(pcall(jit.flush), true, "flush is harmless")
end

do
  H.eq(pcall(jit.opt.start, "hotloop=1"), true, "options accepted")
end

print("jit/110_disabled_runtime ok")
