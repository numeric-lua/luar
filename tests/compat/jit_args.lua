-- tests/compat/jit_args.lua -- jit.on/off/flush argument validation.
local jit = require("jit")
local H = dofile("tests/helpers.lua")
local engine = jit.status() ~= false

H.check(pcall(jit.flush), "flush()")
H.check(pcall(jit.flush, 1), "flush(number)")
H.check(pcall(jit.flush, function () end), "flush(function)")
H.raises(function () jit.flush("x") end, "number or function")
H.raises(function () jit.flush(true) end, "number or function")

H.check(pcall(jit.on, function () end), "on(function)")
H.raises(function () jit.on(true) end, "function expected")
H.eq(jit.status(), engine, "function argument keeps the JIT state")

H.check(pcall(jit.off, function () end), "off(function)")
H.raises(function () jit.off(true) end, "function expected")
H.eq(jit.status(), false, "function argument toggles the JIT globally")
jit.on()
-- A JIT=0 build keeps status false: the engine itself is absent, but the
-- argument validation above still applies.
H.eq(jit.status(), engine, "jit.on() restores the engine state")

jit.flush()
print("compat/jit_args ok")
