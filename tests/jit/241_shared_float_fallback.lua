-- jit/241_shared_float_fallback.lua -- differential coverage for shared k
-- with float values, especially the subtraction fallback.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/241_shared_float_fallback: skipped (no native target)")
  return
end

math.randomseed(0x241)
local bodies = {
  "x*k+y*k+z", "x*k+y*k-z", "x*k-y*k+z", "x*k-y*k-z",
}
local values = {0.5, 1.5, -0.25, 1e-3, 1e6, -2.5, 3.0}

for trial = 1, 400 do
  local body = bodies[(trial - 1) % #bodies + 1]
  local k = values[(trial * 3) % #values + 1]
  local x = math.random(-1000, 1000) + (trial % 2 == 0 and 0.5 or 0.0)
  local y = math.random(-1000, 1000) + (trial % 3 == 0 and 0.5 or 0.0)
  local z = math.random(-1000, 1000)
  local src = string.format([[
local k = %.17g
local function f (x, y, z) return %s end
local function loop (n) local s = 0 for _ = 1, n do s = s + f(%.17g, %.17g, %d) end return s end
return loop
]], k, body, x, y, z)
  local loop = assert(load(src, "=shared_float"))()
  jit.flush()
  jit.off()
  local want = loop(300)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(loop(300), want, body .. " k=" .. tostring(k))
end

collectgarbage("collect")
jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/241_shared_float_fallback ok")
