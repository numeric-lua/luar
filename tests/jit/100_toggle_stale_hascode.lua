-- jit/100_toggle_stale_hascode.lua -- a Proto whose hascode flag is set
-- keeps working after jit.off/on and flush.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/100_toggle_stale_hascode: skipped (no native target)")
  return
end

local function sum (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end

jit.flush()
jit.opt.start("ir=1")
jit.on()

do
  H.eq(sum(1000), 500500, "initial sum")
  H.check(jit.stats().ir_compiled >= 1, "initial compile")
end

do
  jit.off()
  H.eq(sum(1000), 500500, "sum with jit off")
  H.eq(sum(2000), 2001000, "second sum with jit off")
end

do
  jit.on()
  H.eq(sum(3000), 4501500, "sum after re-enable")
end

do
  jit.flush()
  H.eq(sum(4000), 8002000, "sum after flush")
end

do
  for n = 1, 20 do
    H.eq(sum(n), n * (n + 1) / 2, "sum repeat " .. n)
  end
end

print("jit/100_toggle_stale_hascode ok")
