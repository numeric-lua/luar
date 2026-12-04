local jit = require("jit")
local u = require("jit.util")
jit.opt.start("hotloop=1")
local function f(x) local s=0 for i=1,100 do s=s+x+i end return s end
for i=1,30 do f(2) end
local ti = u.traceinfo(1)
print("ti", type(ti), type(ti.nins), type(ti.nk), type(ti.linktype),
  type(ti.link), type(ti.nexit))
print("ti2", ti.linktype == "loop", ti.nins > 0)
local fi = u.funcinfo(f)
print("fi", type(fi), fi.params, fi.isvararg, type(fi.bytecodes),
  type(fi.stackslots), type(fi.source), type(fi.loc), type(fi.nconsts),
  type(fi.upvalues), type(fi.children))
local cf = u.funcinfo(print)
print("cf", type(cf), type(cf.addr), type(cf.upvalues), type(cf.ffid))
local upvalue = 7
local function with_upvalue () return upvalue end
local function bcfunc (x) return x + 1 end
local okbc, bc, mc = pcall(u.funcbc, bcfunc, 0)
print("bc", okbc, type(bc), type(mc), select("#", u.funcbc(bcfunc, 0)),
  select("#", u.funcbc(bcfunc, 9999)))
print("uv", u.funcuvname(with_upvalue, 0),
  select("#", u.funcuvname(with_upvalue, 1)),
  select("#", u.funcuvname(bcfunc, 0)))
print("bcC", pcall(u.funcbc, print, 0) and true or false)
print("same", rawequal(u, jit.util))
print("bad", pcall(u.traceinfo, "x"), select("#", u.traceinfo(0)))
