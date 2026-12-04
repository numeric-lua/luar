-- diff-ffi/jit_args.lua -- jit.on/off/flush argument acceptance.
local jit = require("jit")
local function ok (...) return select(1, ...) and "ok" or "err" end
print("flush", ok(pcall(jit.flush)), ok(pcall(jit.flush, 1)),
  ok(pcall(jit.flush, function () end)), ok(pcall(jit.flush, "x")),
  ok(pcall(jit.flush, true)))
print("on", ok(pcall(jit.on)), ok(pcall(jit.on, function () end)),
  ok(pcall(jit.on, true)), ok(pcall(jit.on, 1)))
print("off", ok(pcall(jit.off)), ok(pcall(jit.off, function () end)),
  ok(pcall(jit.off, true)), ok(pcall(jit.off, 1)))
jit.on()
print("status", jit.status() ~= false and "on" or "off")
