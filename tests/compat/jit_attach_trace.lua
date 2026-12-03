-- tests/compat/jit_attach_trace.lua -- deferred trace start events.
local jit = require("jit")
local H = dofile("tests/helpers.lua")

if jit.status() == false then
  print("compat/jit_attach_trace: skipped (JIT disabled)")
  return
end

local events = {}
jit.attach(function (what, number)
  events[#events + 1] = what .. ":" .. tostring(number)
end, "trace")
jit.opt.start("hotloop=1")
jit.flush()

local function work (n)
  local sum = 0
  for i = 1, n do sum = sum + i end
  return sum
end
for _ = 1, 30 do work(1000) end
jit.status()
H.check(#events >= 1, "no trace start event delivered")
H.check(events[1]:match("^start:%d+$") ~= nil,
        "unexpected event " .. tostring(events[1]))

-- Every trace released by jit.flush produces one stop event.
local trace_count = jit.stats().traces
H.check(trace_count >= 1, "no traces recorded")
jit.flush()
local stops = 0
for _, event in ipairs(events) do
  if event:match("^stop:") then stops = stops + 1 end
end
H.eq(stops, trace_count, "one stop event per released trace")

jit.attach()
local count = #events
for _ = 1, 30 do work(1000) end
jit.status()
H.eq(#events, count, "cleared callback still fired")

-- A callback may flush or disable the JIT while events are drained.
local flushed = 0
jit.attach(function ()
  flushed = flushed + 1
  jit.flush()
end, "trace")
for _ = 1, 30 do work(500) end
jit.status()
H.check(flushed >= 1, "flush-in-callback event was not delivered")
H.eq(jit.status(), true, "flush in the callback must leave the JIT usable")

jit.attach(function () jit.off() end, "trace")
for _ = 1, 30 do work(400) end
jit.status()
jit.on()
jit.attach()

-- A loop whose recording is rejected reports abort with the failed trace
-- number.
local aborts = 0
jit.attach(function (what, number)
  if what == "abort" then
    aborts = aborts + 1
    H.check(type(number) == "number" and number >= 1,
            "bad abort trace number")
  end
end, "trace")
jit.opt.start("hotloop=1")
jit.flush()
local function branching (n)
  local sum = 0
  for i = 1, n do
    if i % 7 == 0 then sum = sum + i end
  end
  return sum
end
for _ = 1, 20 do branching(200) end
jit.status()
H.check(aborts >= 1, "no abort event for a rejected recording")
jit.attach()

H.raises(function () jit.attach(function () end, "record") end,
         "not supported")
print("compat/jit_attach_trace ok")
