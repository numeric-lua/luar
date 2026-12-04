-- tests/compat/jit_util.lua -- the jit.util introspection subset.
local jit = require("jit")
local u = require("jit.util")
local H = dofile("tests/helpers.lua")

H.eq(type(u), "table")
H.eq(type(u.traceinfo), "function")
H.eq(type(u.funcinfo), "function")
H.eq(type(jit.util), "table")
H.check(not rawequal(u, jit.util), "require returns its own jit.util table")

local jit_enabled = jit.status() ~= false
if jit_enabled then
  jit.opt.start("hotloop=1")
  jit.flush()
end
local function work (x)
  local sum = 0
  for i = 1, 100 do sum = sum + x + i end
  return sum
end
for _ = 1, 50 do work(2) end

if jit_enabled then
  local info = u.traceinfo(1)
  H.eq(type(info), "table")
  H.check(info.nins > 0, "traceinfo nins")
  H.eq(info.nk, 0)
  H.eq(info.link, 0)
  H.eq(info.nexit, 0)
  H.eq(info.linktype, "loop")
end
H.eq(select("#", u.traceinfo(0)), 0, "invalid trace yields no values")
H.eq(select("#", u.traceinfo(9999)), 0)
H.raises(function () return u.traceinfo("x") end)

local fi = u.funcinfo(work)
H.eq(type(fi), "table")
H.check(rawequal(fi.func, work), "funcinfo returns the function")
H.eq(fi.params, 1)
H.eq(fi.isvararg, false)
H.eq(fi.nconsts, 0)
H.eq(fi.upvalues, 0)
H.eq(fi.children, false)
H.check(fi.bytecodes > 0, "bytecodes")
H.check(fi.stackslots > 0, "stackslots")
H.eq(type(fi.source), "string")
H.eq(type(fi.loc), "string")
H.eq(type(fi.linedefined), "number")
H.eq(type(fi.lastlinedefined), "number")
H.eq(type(fi.currentline), "number")
H.eq(u.funcinfo(work, 1).params, 1)

local cf = u.funcinfo(print)
H.eq(type(cf), "table")
H.eq(type(cf.addr), "number")
H.eq(type(cf.upvalues), "number")
H.eq(cf.ffid, 0)

local upvalue = 3
local function with_upvalue () return upvalue end
local bc, mc = u.funcbc(work, 0)
H.eq(type(bc), "number")
H.eq(mc, 0)
H.eq(select("#", u.funcbc(work, 0)), 2)
H.eq(select("#", u.funcbc(work, 9999)), 0)
H.eq(u.funcuvname(with_upvalue, 0), "upvalue")
H.eq(select("#", u.funcuvname(with_upvalue, 1)), 0)
H.eq(select("#", u.funcuvname(work, 0)), 0)
H.raises(function () return u.funcbc(print, 0) end, "Lua function")
H.raises(function () return u.funcuvname(print, 0) end, "Lua function")

H.raises(function () return u.funcinfo(1) end)
H.raises(function () return u.funcinfo(work, "x") end)

if jit_enabled then jit.flush() end
print("compat/jit_util ok")
