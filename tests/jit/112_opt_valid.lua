-- jit/112_opt_valid.lua -- accepted jit.opt.start options.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/112_opt_valid: skipped (no native target)")
  return
end

do
  H.eq(pcall(jit.opt.start, "hotloop=10", "hotexit=2"), true, "hot options")
end

do
  H.eq(pcall(jit.opt.start, "tryside=2"), true, "tryside")
end

do
  H.eq(pcall(jit.opt.start, "instunroll=4", "loopunroll=15",
             "callunroll=3", "recunroll=2"), true, "unroll options")
end

do
  H.eq(pcall(jit.opt.start, "sizemcode=32", "maxmcode=512"), true,
       "code size options")
end

do
  H.eq(pcall(jit.opt.start, "ir=1", "sink=0"), true, "IR/sink options")
end

print("jit/112_opt_valid ok")
