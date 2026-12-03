-- tests/compat/jit_attach.lua -- the supported jit.attach surface.
local jit = require("jit")
local H = dofile("tests/helpers.lua")

H.eq(type(jit.attach), "function")

local events = {}
jit.attach(function (what) events[#events + 1] = what end, "flush")
jit.flush()
H.eq(#events, 1, "flush callback fired once")
H.eq(events[1], "flush")

jit.attach()
jit.flush()
H.eq(#events, 1, "jit.attach() clears the callback")
jit.attach(nil)
jit.flush()
H.eq(#events, 1, "jit.attach(nil) clears the callback")

-- "trace" is accepted (start events are covered by jit_attach_trace.lua);
-- "record" is still rejected explicitly.
H.raises(function () jit.attach(function () end, "record") end,
         "not supported")
H.raises(function () jit.attach(function () end, "bogus") end, "unknown")
H.raises(function () jit.attach(1, "flush") end, "function")

jit.attach(function () error("boom") end, "flush")
H.check(pcall(jit.flush), "callback errors are ignored")
jit.attach()

print("compat/jit_attach ok")
