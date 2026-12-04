-- tests/compat/jit_args.lua -- jit.on/off/flush argument validation.
local jit = require("jit")
local H = dofile("tests/helpers.lua")

H.check(pcall(jit.flush), "flush()")
H.check(pcall(jit.flush, 1), "flush(number)")
H.check(pcall(jit.flush, function () end), "flush(function)")
H.raises(function () jit.flush("x") end, "number or function")
H.raises(function () jit.flush(true) end, "number or function")

H.check(pcall(jit.on, function () end), "on(function)")
H.raises(function () jit.on(true) end, "function expected")
H.check(jit.status() ~= false, "function argument keeps the JIT on")

H.check(pcall(jit.off, function () end), "off(function)")
H.raises(function () jit.off(true) end, "function expected")
H.eq(jit.status(), false, "function argument toggles the JIT globally")
jit.on()
H.eq(jit.status(), true, "jit.on() restores the engine")

jit.flush()
print("compat/jit_args ok")
