-- jit/181_ir_j2_fallback.lua -- ir=1 enables the J4 for-loop tracer, but it
-- must not disable the J2 while/repeat emitter for shapes J4 cannot record.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/181_ir_j2_fallback: skipped (no native target)")
  return
end

local function while_sum (n)
  local i, s = 0, 0
  while i < n do s = s + i; i = i + 1 end
  return s
end

local function repeat_sum (n)
  local i, s = 0, 0
  repeat s = s + i; i = i + 1 until i >= n
  return s
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

H.eq(while_sum(1000), 499500)
H.check(jit.stats().compiled >= 1,
        "J2 did not compile a while loop under ir=1")

jit.flush()
H.eq(repeat_sum(1000), 499500)
H.check(jit.stats().compiled >= 1,
        "J2 did not compile a repeat loop under ir=1")

-- A while loop is not a J4 root, so a float body must still reach J2
-- rather than staying interpreted.  (Float-controlled for loops are J4
-- roots since the native float FORLOOP emitter landed.)
jit.flush()
local function float_while (n)
  local i, s = 0.0, 0.0
  while i < n do s = s + i; i = i + 1.0 end
  return s
end
H.eq(float_while(1000), 499500.0)
H.check(jit.stats().compiled >= 1,
        "J2 did not compile a float while loop under ir=1")

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10")
jit.on()
print("jit/181_ir_j2_fallback ok")
