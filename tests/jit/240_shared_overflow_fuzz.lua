-- jit/240_shared_overflow_fuzz.lua -- integer wrap differential fuzz for
-- the folded shared-upvalue forms.
local H = dofile("tests/helpers.lua")
if jit.status() ~= true then
  print("jit/240_shared_overflow_fuzz: skipped (no native target)")
  return
end

math.randomseed(0x240)
local interesting = {
  0, 1, -1, 2, -2, 3, -3, 7, -7,
  math.maxinteger, math.mininteger,
  math.maxinteger - 1, math.mininteger + 1,
  1 << 40, -(1 << 40), (1 << 62), -(1 << 62),
}

local function pick ()
  if math.random(2) == 1 then
    return interesting[math.random(#interesting)]
  end
  return math.random(-1000000, 1000000)
end

for trial = 1, 600 do
  local k = pick()
  local x = pick()
  local y = pick()
  local src = string.format([[
local k = %d
local function f (x, y) return x * k + y * k end
local function g (x, y) return x * k - y * k end
local function loop (n) local s = 0 for _ = 1, n do s = s + f(%d, %d) end return s end
local function loop2 (n) local s = 0 for _ = 1, n do s = s + g(%d, %d) end return s end
return loop, loop2
]], k, x, y, x, y)
  local loop, loop2 = assert(load(src, "=shared_ovf"))()
  jit.flush()
  jit.off()
  local wa, ws = loop(200), loop2(200)
  jit.flush()
  jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
  jit.on()
  H.eq(loop(200), wa, "add trial " .. trial .. " k=" .. k)
  H.eq(loop2(200), ws, "sub trial " .. trial .. " k=" .. k)
end

collectgarbage("collect")
jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/240_shared_overflow_fuzz ok")
