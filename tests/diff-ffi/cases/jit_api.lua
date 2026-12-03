-- diff-ffi/jit_api.lua -- jit.status/on/off/flush and jit.opt.start basics.
local jit = require("jit")
local function state ()
  local on = jit.status()
  return on and "on" or "off"
end

print(state())
jit.off()
print(state())
print(pcall(function () jit.on() end) and "on-ok" or "on-error")
print(state())
print(type(jit.flush))
print(type(jit.opt.start))
print(pcall(function () jit.opt.start("hotloop=1") end) and "opt-ok" or
  "opt-error")
print(state())
jit.flush()
print("flushed " .. state())
