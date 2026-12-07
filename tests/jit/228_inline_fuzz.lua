-- jit/228_inline_fuzz.lua -- deterministic differential fuzz of the J4
-- leaf-call inliner: every accepted/rejected affine shape must agree with
-- the interpreter for integer, float and mixed upvalues.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/228_inline_fuzz: skipped (no native target)")
  return
end

local function lit (v)
  if math.type(v) == "integer" then return tostring(v) end
  return string.format("%.17g", v)
end

-- body uses x and y; one-argument bodies simply ignore y in the source
local bodies = {
  "x*k", "x*k+c", "c+x*k", "x*k-c", "c-x*k", "x*k*c", "c*(x*k)",
  "x*k+y", "x+y*k", "y*k+x",
  "x*k+y*c", "x*k-y*c", "x*k*(y*c)",
  "x*k+y*k", "x*k-y*k", "x*k*(y*k)",
}

local values = {3, -5, 7, 0, 1, 1.5, -0.25, 0.5, 1e6, -1e-3}
math.randomseed(0x228)
for trial = 1, 3000 do
  local body = bodies[(trial - 1) % #bodies + 1]
  local k = values[(trial - 1) % #values + 1]
  local c = values[(trial * 3) % #values + 1]
  local src = string.format([[
local k, c = %s, %s
local function f (x, y) return %s end
local function loop (n)
  local s = 0
  for i = 1, n do s = s + f(i, 2) end
  return s
end
return loop, function (v) k = v end, function (v) c = v end
]], lit(k), lit(c), body)
  local chunk = assert(load(src, "=inline_fuzz"))
  local loop, setk, setc = chunk()
  jit.flush()
  jit.off()
  local want = loop(1200)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  local got = loop(1200)
  H.eq(got, want, "case " .. trial .. " " .. body .. " k=" .. lit(k) .. " c=" .. lit(c))

  -- Mutate both upvalues between runs, including integer/float tag changes.
  local k2 = values[(trial * 5 + 1) % #values + 1]
  local c2 = values[(trial * 7 + 2) % #values + 1]
  setk(k2)
  setc(c2)
  jit.off()
  local want2 = loop(900)
  jit.on()
  local got2 = loop(900)
  H.eq(got2, want2,
       "mutated case " .. trial .. " " .. body ..
       " k=" .. lit(k2) .. " c=" .. lit(c2))
  if trial % 17 == 0 then
    collectgarbage("step", 1)
  end
  if trial % 29 == 0 then
    collectgarbage("collect")
  end
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/228_inline_fuzz ok")
