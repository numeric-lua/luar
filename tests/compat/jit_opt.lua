-- tests/compat/jit_opt.lua -- jit.opt.start option validation.
local jit = require("jit")
local H = dofile("tests/helpers.lua")

H.check(pcall(jit.opt.start), "no options")
H.check(pcall(jit.opt.start, "maxtrace=100"), "accepted no-op")
H.check(pcall(jit.opt.start, "sizemcode=64"), "accepted no-op size")
H.check(pcall(jit.opt.start, "gc64=1"), "accepted no-op boolean")
H.check(pcall(jit.opt.start, "hotloop=1"), "hotloop")
H.check(pcall(jit.opt.start, "hotloop=0"), "hotloop zero")
H.check(pcall(jit.opt.start, "hotexit=0"), "hotexit zero")
H.check(pcall(jit.opt.start, "ir=0"), "ir zero")
H.check(pcall(jit.opt.start, "ir=1"), "ir one")
H.check(pcall(jit.opt.start, "table=1"), "table")
H.check(pcall(jit.opt.start, "tint=0"), "tint")
H.check(pcall(jit.opt.start, "call=1"), "call")
H.check(pcall(jit.opt.start, "alloc=0"), "alloc")

H.raises(function () jit.opt.start("bogus=1") end, "unknown option")
H.raises(function () jit.opt.start("hotloop") end, "invalid option")
H.raises(function () jit.opt.start("=1") end, "invalid option")
H.raises(function () jit.opt.start("hotloop=-1") end, "invalid value")
H.raises(function () jit.opt.start("hotloop=x") end, "invalid value")
H.raises(function () jit.opt.start("hotloop=") end, "invalid value")
H.raises(function () jit.opt.start("ir=2") end, "invalid value")
H.raises(function () jit.opt.start("table=2") end, "invalid value")
H.raises(function () jit.opt.start("maxtrace=1x") end, "invalid value")
H.raises(function () jit.opt.start("too_long_option_name_that_exceeds_the_buffer=1") end)

-- Restore a conventional hot threshold for the rest of the suite.
jit.opt.start("hotloop=56", "hotexit=2", "ir=0", "table=0", "tint=0",
  "call=0", "alloc=0")
jit.flush()
print("compat/jit_opt ok")
