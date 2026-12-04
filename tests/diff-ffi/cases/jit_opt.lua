-- diff-ffi/jit_opt.lua -- option validation shared with LuaJIT.
local jit = require("jit")
local function ok (okay) return okay and "ok" or "err" end
print("valid", ok(pcall(jit.opt.start, "hotloop=1")),
  ok(pcall(jit.opt.start, "hotloop=0")),
  ok(pcall(jit.opt.start, "hotexit=0")),
  ok(pcall(jit.opt.start, "maxtrace=100")))
print("invalid", ok(pcall(jit.opt.start, "bogus=1")),
  ok(pcall(jit.opt.start, "hotloop")),
  ok(pcall(jit.opt.start, "hotloop=-1")),
  ok(pcall(jit.opt.start, "hotloop=x")))
