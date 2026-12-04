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
print("same", rawequal(u, jit.util))
print("bad", pcall(u.traceinfo, "x"), select("#", u.traceinfo(0)))
