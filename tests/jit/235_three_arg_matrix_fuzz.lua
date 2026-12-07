-- jit/235_three_arg_matrix_fuzz.lua -- all 18 three-argument/one-upvalue
-- shapes, generated from source, with mutation and tag changes.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/235_three_arg_matrix_fuzz: skipped (no native target)")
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
  for _, k0 in ipairs{3, 1.5} do
    local src = string.format([[
local k = %s
local function f (x, y, z) return %s end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, 2, 3) end
  return s
end
return loop, function (v) k = v end
]], tostring(k0), body)
    local loop, setk = assert(load(src, "=three_arg_fuzz"))()
    jit.flush()
    jit.off()
    local want = loop(1000)
    jit.flush()
    jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
    jit.on()
    local got = loop(1000)
    H.eq(got, want, body .. " k=" .. tostring(k0))
    H.check(jit.stats().ir_executed > 0,
            body .. " k=" .. tostring(k0) .. " did not execute natively")
    local k1 = (k0 == 3) and 1.5 or 5
    setk(k1)
    jit.off()
    local want2 = loop(700)
    jit.on()
    H.eq(loop(700), want2, body .. " mutated k=" .. tostring(k1))
  end
end

collectgarbage("collect")
jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/235_three_arg_matrix_fuzz ok")
