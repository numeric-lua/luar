-- jit/222_meta_upval_index.lua -- an upvalue table with a pure
-- `__index = function (_, k) return k * C end` uses the native multiplier
-- specialization instead of the raw-sum tint helper.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/222_meta_upval_index: skipped (no native target)")
  return
end

local N = 200

-- Closure upvalue: this is the shape the tint helper used to claim first.
do
  local M = setmetatable({}, {
    __index = function (_, k) return k * 3 end,
  })
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + M[i] end
    return s
  end
  jit.flush()
  jit.opt.start("ir=0", "hotloop=1", "tint=1")
  jit.on()
  local got = sum(N)
  H.eq(got, 3 * N * (N + 1) / 2, "upvalue meta sum")
  H.check(jit.stats().mcode > 0, "upvalue meta loop did not compile")

  -- Rebind the upvalue to a plain table: the native entry guard must exit
  -- and the interpreter must use the new binding.
  local plain = {}
  for i = 1, N do plain[i] = i * 3 end
  M = plain
  H.eq(sum(N), 3 * N * (N + 1) / 2, "rebound plain table")
end

-- A register table keeps the existing specialization.
do
  local T = setmetatable({}, {
    __index = function (_, k) return k * 5 end,
  })
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + T[i] end
    return s
  end
  jit.flush()
  jit.opt.start("ir=0", "hotloop=1", "tint=1")
  jit.on()
  local got = sum(N)
  H.eq(got, 5 * N * (N + 1) / 2, "register meta sum")
  H.check(jit.stats().mcode > 0, "register meta loop did not compile")
end

-- A metatable function with a side effect is not the pure shape; it must
-- stay correct even when the fast specialization declines.
do
  local calls = 0
  local M = setmetatable({}, {
    __index = function (_, k)
      calls = calls + 1
      return k * 2
    end,
  })
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + M[i] end
    return s
  end
  jit.flush()
  jit.opt.start("ir=0", "hotloop=1", "tint=1")
  jit.on()
  H.eq(sum(N), 2 * N * (N + 1) / 2, "side-effecting meta sum")
  H.eq(calls, N, "metamethod calls")
end

-- Changing the metatable after compilation falls back to the interpreter.
do
  local M = setmetatable({}, {
    __index = function (_, k) return k * 2 end,
  })
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + M[i] end
    return s
  end
  jit.flush()
  jit.opt.start("ir=0", "hotloop=1", "tint=1")
  jit.on()
  H.eq(sum(N), 2 * N * (N + 1) / 2, "initial meta sum")
  setmetatable(M, { __index = function (_, k) return k * 7 end })
  H.eq(sum(N), 7 * N * (N + 1) / 2, "replaced metatable")
end

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0", "tint=1")
print("jit/222_meta_upval_index ok")
