-- jit/247_three_arg_guard_fuzz.lua -- all three-argument/one-upvalue forms
-- must guard all argument slots when y/z change tag.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/247_three_arg_guard_fuzz: skipped (no native target)")
  return
end

local ops = {"+", "-", "*"}
local bodies = {}
for _, o1 in ipairs(ops) do
  for _, o2 in ipairs(ops) do
    bodies[#bodies + 1] = "x*k" .. o1 .. "y" .. o2 .. "z"
    bodies[#bodies + 1] = "x" .. o1 .. "y" .. o2 .. "z*k"
  end
end

for _, body in ipairs(bodies) do
  local src = string.format([[
local k = 3
local y, z = 2, 3
local function f (x, y, z) return %s end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, y, z) end
  return s
end
return loop
]], body)
  local loop = assert(load(src, "=guard_fuzz"))()
  jit.flush()
  jit.off()
  local want = loop(1000)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(loop(1000), want, body)
end

-- The mutation is checked separately with a fixed Proto: change the y/z
-- argument slots between int and float after the trace is installed.
local src = [[
local k = 3
local function f (x, y, z) return x*k + y + z end
local y, z = 2, 3
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, y, z) end
  return s
end
return loop, function (a, b) y, z = a, b end
]]
local chunk = assert(load(src, "=guard_mut"))
local loop, setargs = chunk()
jit.flush()
jit.off()
local wi = loop(1000)
setargs(2.5, 3.5)
local wf = loop(1000)
setargs(2, 3)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop(1000), wi, "int args")
setargs(2.5, 3.5)
H.eq(loop(1000), wf, "float args")
H.check(math.type(loop(10)) == "float", "mixed result type")
setargs(2, 3)
H.eq(loop(1000), wi, "int restored")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/247_three_arg_guard_fuzz ok")
