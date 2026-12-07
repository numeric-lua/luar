-- jit/179_j4_float_for.lua -- J4 float-controlled for loops.
--
-- The recorder used to accept a float-controlled loop whose body contained
-- only integer operations and then run it through the integer FORLOOP
-- emitter, treating the double payloads in R[A..A+2] as an integer
-- count/step/index: the loop never terminated.  The recorder now rejects
-- ambiguous triplets and the emitter has an exact float FORLOOP form, so
-- this shape must compile and run natively with the right trip count.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/179_j4_float_for: skipped (no native target)")
  return
end

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local function int_body (n)
  local s = 0
  for i = 1.0, n do s = s + 1 end
  return s
end
H.eq(int_body(2000), 2000)
H.check(jit.stats().ir_compiled >= 1,
        "float-controlled FORLOOP was not compiled by J4")
H.check(jit.stats().ir_executed >= 1,
        "float-controlled FORLOOP was not executed by J4")

local function float_body (n)
  local s = 0.0
  for i = 0.5, n, 0.5 do s = s + i end
  return s
end
H.eq(float_body(100), 10050.0)

local function descending (n)
  local s = 0
  for i = n, 1.0, -1 do s = s + i end
  return s
end
H.eq(descending(200), 20100)

-- An integer-controlled loop must still use the integer FORLOOP form.
local function integer_loop (n)
  local s = 0
  for i = 1, n do s = s + i end
  return s
end
H.eq(integer_loop(1000), 500500)
H.check(jit.stats().ir_compiled >= 2,
        "integer for loop was not compiled by J4")

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10")
jit.on()
print("jit/179_j4_float_for ok")
