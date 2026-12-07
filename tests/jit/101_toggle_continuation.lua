-- jit/101_toggle_continuation.lua -- continuation fast path across JIT toggles.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/101_toggle_continuation: skipped (no native target)")
  return
end

local function add (a, b) return a + b end
local function run (n)
  local s = 0
  for i = 1, n do s = add(s, i) end
  return s
end

jit.flush()
jit.opt.start("ir=1")
jit.on()

do H.eq(run(1000), 500500, "initial calls") end

do
  jit.off()
  H.eq(run(1000), 500500, "calls with jit off")
  H.eq(run(2000), 2001000, "second calls with jit off")
end

do
  jit.on()
  H.eq(run(3000), 4501500, "calls after re-enable")
end

do
  jit.flush()
  H.eq(run(4000), 8002000, "calls after flush")
end

do
  for n = 1, 20 do
    H.eq(run(n), n * (n + 1) / 2, "calls repeat " .. n)
  end
end

print("jit/101_toggle_continuation ok")
