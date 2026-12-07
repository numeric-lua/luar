-- jit/243_shared_mul_overflow.lua -- integer wrap fuzz for x*k*(y*k).
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/243_shared_mul_overflow: skipped (no native target)")
  return
end

math.randomseed(0x243)
local interesting = {
  0, 1, -1, 2, -2, 3, -3, 7, -7,
  math.maxinteger, math.mininteger,
  math.maxinteger - 1, math.mininteger + 1,
  1 << 40, -(1 << 40), 1 << 62, -(1 << 62),
}
local function pick ()
  if math.random(2) == 1 then
    return interesting[math.random(#interesting)]
  end
  return math.random(-1000000, 1000000)
end

for trial = 1, 600 do
  local k, x, y = pick(), pick(), pick()
  local src = string.format([[
local k = %d
local function f (x, y) return x * k * (y * k) end
local function loop (n) local s = 0 for _ = 1, n do s = s + f(%d, %d) end return s end
return loop
]], k, x, y)
  local loop = assert(load(src, "=shared_mul_ovf"))()
  jit.flush()
  jit.off()
  local want = loop(200)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(loop(200), want, "trial " .. trial .. " k=" .. k)
end

collectgarbage("collect")
jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/243_shared_mul_overflow ok")
