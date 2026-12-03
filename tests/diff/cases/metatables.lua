-- diff/metatables.lua -- metamethod dispatch and inheritance.
local out = {}
local function add (fmt, ...) out[#out + 1] = string.format(fmt, ...) end

local Base = { greet = function () return "base" end }
Base.__index = Base
local Middle = setmetatable({}, { __index = Base })
local Leaf = setmetatable({}, { __index = Middle })
Leaf.__index = Leaf
local leaf = setmetatable({}, Leaf)
add("chain %s", leaf:greet())
add("rawget %s", tostring(rawget(leaf, "greet")))

local log = {}
local guard = setmetatable({}, {
  __index = function (_, k) log[#log + 1] = "get:" .. k; return k end,
  __newindex = function (t, k, v) log[#log + 1] = "set:" .. k; rawset(t, k, v) end,
})
add("index %s", guard.alpha)
guard.beta = 2
add("log %s", table.concat(log, ","))

local eq = setmetatable({ id = 1 }, { __eq = function (a, b) return a.id == b.id end })
local eq2 = setmetatable({ id = 1 }, getmetatable(eq))
local eq3 = setmetatable({ id = 2 }, getmetatable(eq))
add("eq %s %s", tostring(eq == eq2), tostring(eq == eq3))

local cmp = setmetatable({ n = 1 }, {
  __lt = function (a, b) return a.n < b.n end,
  __le = function (a, b) return a.n <= b.n end,
})
local cmp2 = setmetatable({ n = 2 }, getmetatable(cmp))
add("lt %s %s", tostring(cmp < cmp2), tostring(cmp2 < cmp))

local shown = setmetatable({}, { __tostring = function () return "shown!" end })
add("tostring %s", tostring(shown))
local callable = setmetatable({}, { __call = function (_, x) return x * 2 end })
add("call %d", callable(21))
local len = setmetatable({}, { __len = function () return 42 end })
add("len %d", #len)
local cat = setmetatable({}, { __concat = function (a, b) return "cat" end })
add("concat %s", cat .. "x")

print(table.concat(out, "\n"))
