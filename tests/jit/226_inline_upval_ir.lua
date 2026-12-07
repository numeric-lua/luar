-- jit/226_inline_upval_ir.lua -- J4 inlines a one-parameter Lua closure
-- whose leaf body reads a captured upvalue (GETUPVAL; ADD/SUB/MUL;
-- RETURN1).  The closure identity is CGUARDed at the call site and the
-- upvalue is loaded through LUAR_IR_ULOADI on every iteration, so a
-- same-tag value change stays native while a tag change exits at the CALL
-- pc with the stack intact for the interpreter's generic call.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/226_inline_upval_ir: skipped (no native target)")
  return
end

local k = 7
local function fmul (x) return x * k end
local function faddr (x) return k + x end
local function fsubr (x) return k - x end
local function fsubl (x) return x - k end

local function loop (f, n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end

-- Per-shape loop bodies (a trace is installed per Proto, so each inlined
-- form needs its own textual loop to compile independently).
local function loop_mul (n)
  local s = 0
  for i = 1, n do s = s + fmul(i) end
  return s
end
local function loop_addr (n)
  local s = 0
  for i = 1, n do s = s + faddr(i) end
  return s
end
local function loop_subr (n)
  local s = 0
  for i = 1, n do s = s + fsubr(i) end
  return s
end
local function loop_subl (n)
  local s = 0
  for i = 1, n do s = s + fsubl(i) end
  return s
end

-- Reference results without any native code.
jit.flush()
jit.off()
local want_mul = loop_mul(2000)
local want_add = loop_addr(2000)
local want_subr = loop_subr(2000)
local want_subl = loop_subl(2000)

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

H.eq(loop_mul(2000), want_mul, "x * k")
H.eq(loop_addr(2000), want_add, "k + x")
H.eq(loop_subr(2000), want_subr, "k - x")
H.eq(loop_subl(2000), want_subl, "x - k")

local st = jit.stats()
H.check(st.ir_compiled >= 4, "upvalue leaf traces compiled")
H.check(st.ir_executed >= 4, "upvalue leaf traces ran")
H.check(st.ir_call_exits == 0, "unexpected call exits")

-- A same-tag upvalue mutation between runs must be picked up: ULOADI
-- re-reads the value on every iteration.
k = 11
H.eq(loop(fmul, 2000), 11 * 2000 * 2001 // 2, "upvalue value mutation")

-- A tag change (integer to float) makes ULOADI fail at the CALL pc; the
-- interpreter performs the generic call with the slot intact.
k = 0.5
local gotf = loop(fmul, 2000)
H.eq(gotf, 0.5 * (2000 * 2001) / 2, "upvalue tag change to float")
H.check(math.type(gotf) == "float", "float result type")
k = 7

-- Two closures over the same Proto with different captures: the CGUARD
-- identity check keeps each result exact (the second one may exit to the
-- interpreter on the first trace; results must never diverge).
local function mk (c) return function (x) return x + c end end
local fa, fb = mk(3), mk(9)
H.eq(loop(fa, 1500), 1500 * 1501 // 2 + 3 * 1500, "closure instance A")
H.eq(loop(fb, 1500), 1500 * 1501 // 2 + 9 * 1500, "closure instance B")
H.eq(loop(fa, 1500), 1500 * 1501 // 2 + 3 * 1500, "closure instance A again")

-- A fresh closure per outer call still produces exact results.
local function with_fresh (n)
  local f = mk(5)
  return loop(f, n)
end
H.eq(with_fresh(1500), 1500 * 1501 // 2 + 5 * 1500, "fresh closure per call")

-- GC pressure: the closure and its upvalue stay anchored through the slot.
collectgarbage("incremental")
local acc = 0
for round = 1, 20 do
  acc = acc + loop(fmul, 500)
  collectgarbage("step", 1)
end
H.eq(acc, 20 * (7 * 500 * 501 // 2), "gc-stressed upvalue inline")
collectgarbage("generational")
collectgarbage("collect")

-- Float upvalues inline through ULOADF + FADD/FSUB/FMUL; the result type
-- must stay exactly the interpreter's (float).
local q = 0.5
local function gmul (x) return x * q end
local function gadd (x) return q + x end
local function gsubr (x) return q - x end
local function gsubl (x) return x - q end

local function loopf_mul (n)
  local s = 0.0
  for i = 1, n do s = s + gmul(i) end
  return s
end
local function loopf_add (n)
  local s = 0.0
  for i = 1, n do s = s + gadd(i) end
  return s
end
local function loopf_subr (n)
  local s = 0.0
  for i = 1, n do s = s + gsubr(i) end
  return s
end
local function loopf_subl (n)
  local s = 0.0
  for i = 1, n do s = s + gsubl(i) end
  return s
end

jit.flush()
jit.off()
local wf_mul = loopf_mul(2000)
local wf_add = loopf_add(2000)
local wf_subr = loopf_subr(2000)
local wf_subl = loopf_subl(2000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

H.eq(loopf_mul(2000), wf_mul, "x * 0.5")
H.eq(loopf_add(2000), wf_add, "0.5 + x")
H.eq(loopf_subr(2000), wf_subr, "0.5 - x")
H.eq(loopf_subl(2000), wf_subl, "x - 0.5")
H.check(math.type(loopf_mul(10)) == "float", "float result type kept")

-- Same-tag float mutation stays native; a float->integer tag change makes
-- ULOADF fail at the CALL pc and the interpreter computes the exact
-- integer-typed result.
q = 1.5
jit.off()
local wf_mut = loopf_mul(1500)
jit.on()
jit.opt.start("ir=1", "hotloop=1")
H.eq(loopf_mul(1500), wf_mut, "float upvalue mutation")
q = 2
jit.off()
local wf_int = loopf_mul(1500)
jit.on()
jit.opt.start("ir=1", "hotloop=1")
local got_int = loopf_mul(1500)
H.eq(got_int, wf_int, "float upvalue became integer")
H.check(math.type(got_int) == math.type(wf_int),
        "result type matches the interpreter")
q = 0.5

-- Two-op chained bodies (GETUPVAL first, ops accumulating in the upvalue
-- temp) inline as well; two upvalues or a temp before the GETUPVAL stay on
-- the interpreter and must remain exact.
local h1 = function (x) return x * k + 3 end
local h2 = function (x) return x * k - x end
local h3 = function (x) return k * 2 * x end
local function loop_h1 (n)
  local s = 0
  for i = 1, n do s = s + h1(i) end
  return s
end
local function loop_h2 (n)
  local s = 0
  for i = 1, n do s = s + h2(i) end
  return s
end
local function loop_h3 (n)
  local s = 0
  for i = 1, n do s = s + h3(i) end
  return s
end
jit.flush()
jit.off()
local wh1, wh2, wh3 = loop_h1(2000), loop_h2(2000), loop_h3(2000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop_h1(2000), wh1, "x * k + 3")
H.eq(loop_h2(2000), wh2, "x * k - x")
H.eq(loop_h3(2000), wh3, "k * 2 * x")
do
  local st2 = jit.stats()
  H.check(st2.ir_executed >= 3, "two-op leaf traces did not run")
end

-- Two captured integer upvalues in the affine shape x*k + c inline using
-- a+2 as scratch.  A temp built before GETUPVAL remains a fallback.
local c = 3
local function g_two_uv (x) return x * k + c end   -- two upvalues
local function g_tmp_first (x) return (x + 1) * k end  -- temp before GETUPVAL
local function loop_g (f, n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end
local function loop_two (n)
  local s = 0
  for i = 1, n do s = s + g_two_uv(i) end
  return s
end
jit.flush()
jit.off()
local wg1 = loop_g(g_two_uv, 2000)
local wg2 = loop_g(g_tmp_first, 2000)
local wt = loop_two(2000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1")
jit.on()
local before_uv2 = jit.stats().ir_executed
H.eq(loop_two(2000), wt, "two upvalues affine direct")
H.check(jit.stats().ir_executed > before_uv2,
        "two-upvalue affine trace did not execute")
H.eq(loop_g(g_two_uv, 2000), wg1, "two upvalues affine indirect")
H.eq(loop_g(g_tmp_first, 2000), wg2, "temp-first fallback")

-- The upvalues are re-read every iteration: a same-type mutation is
-- observed, and a tag change makes ULOAD2 restore the function slot and
-- fall back to the interpreter at the CALL pc.
c = 5
H.eq(loop_two(2000), 7 * 2000 * 2001 // 2 + 5 * 2000,
     "two upvalues value mutation")
c = 0.5
H.eq(loop_two(2000), 7 * 2000 * 2001 // 2 + 0.5 * 2000,
     "two upvalues tag change")
c = 3

-- GC pressure with the second upvalue live in the scratch slot.
collectgarbage("incremental")
local gc_acc = 0
for _ = 1, 20 do
  gc_acc = gc_acc + loop_two(300)
  collectgarbage("step", 1)
end
H.eq(gc_acc, 20 * (7 * 300 * 301 // 2 + 3 * 300),
     "gc-stressed two-upvalue inline")
collectgarbage("generational")
collectgarbage("collect")

-- The same affine shape with two float upvalues uses ULOADF/FMUL/FADD.
local fk, fc = 1.5, 0.25
local function g_two_uvf (x) return x * fk + fc end
local function loop_twof (n)
  local s = 0.0
  for i = 1, n do s = s + g_two_uvf(i) end
  return s
end
jit.flush()
jit.off()
local wf = loop_twof(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_uv2f = jit.stats().ir_executed
H.eq(loop_twof(1000), wf, "float two-upvalue affine")
H.check(jit.stats().ir_executed > before_uv2f,
        "float two-upvalue trace did not execute")
fc = 0.5
H.eq(loop_twof(1000), 1.5 * 1000 * 1001 / 2 + 0.5 * 1000,
     "float two-upvalue value mutation")
fc = 2
H.eq(loop_twof(1000), 1.5 * 1000 * 1001 / 2 + 2 * 1000,
     "float two-upvalue tag change")
fc = 0.25
fk = 2
H.eq(loop_twof(1000), 2 * 1000 * 1001 / 2 + 0.25 * 1000,
     "float two-upvalue first tag change")
fk = 1.5
collectgarbage("incremental")
local gc_f = 0.0
for _ = 1, 20 do
  gc_f = gc_f + loop_twof(300)
  collectgarbage("step", 1)
end
H.check(math.abs(gc_f - 20 * (1.5 * 300 * 301 / 2 + 0.25 * 300)) < 1e-9,
        "float two-upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

-- The second affine op can be SUB or MUL, for both numeric flavours.
local function g_sub (x) return x * k - c end
local function g_mul (x) return x * k * c end
local function loop_sub (n)
  local s = 0
  for i = 1, n do s = s + g_sub(i) end
  return s
end
local function loop_mul (n)
  local s = 0
  for i = 1, n do s = s + g_mul(i) end
  return s
end
jit.flush()
jit.off()
local ws, wm = loop_sub(2000), loop_mul(2000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_ops = jit.stats().ir_executed
H.eq(loop_sub(2000), ws, "two-upvalue subtract")
H.eq(loop_mul(2000), wm, "two-upvalue multiply")
H.check(jit.stats().ir_executed >= before_ops + 2,
        "two-upvalue subtract/multiply traces did not execute")

local function g_subf (x) return x * fk - fc end
local function g_mulf (x) return x * fk * fc end
local function loop_subf (n)
  local s = 0.0
  for i = 1, n do s = s + g_subf(i) end
  return s
end
local function loop_mulf (n)
  local s = 0.0
  for i = 1, n do s = s + g_mulf(i) end
  return s
end
jit.flush()
jit.off()
local wsf, wmf = loop_subf(1000), loop_mulf(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop_subf(1000), wsf, "float two-upvalue subtract")
H.eq(loop_mulf(1000), wmf, "float two-upvalue multiply")

-- Mixed numeric flavours: integer k with float c and float k with
-- integer c.  ULOADI/ULOADF are typed independently; FADD/FSUB/FMUL
-- apply Lua's mixed numeric promotion.
local mk, mc = 7, 0.25
local function g_mix1 (x) return x * mk + mc end
local function loop_mix1 (n)
  local s = 0.0
  for i = 1, n do s = s + g_mix1(i) end
  return s
end
jit.flush()
jit.off()
local wm1 = loop_mix1(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_mix = jit.stats().ir_executed
H.eq(loop_mix1(1000), wm1, "mixed int-k float-c")
H.check(jit.stats().ir_executed > before_mix,
        "mixed int-k float-c trace did not execute")
mc = 0.5
H.eq(loop_mix1(1000), 7 * 1000 * 1001 / 2 + 0.5 * 1000,
     "mixed int-k float-c mutation")
mc = 2
H.eq(loop_mix1(1000), 7 * 1000 * 1001 / 2 + 2 * 1000,
     "mixed float-c tag change")
mc = 0.25

local fk2, ci2 = 1.5, 3
local function g_mix2 (x) return x * fk2 + ci2 end
local function loop_mix2 (n)
  local s = 0.0
  for i = 1, n do s = s + g_mix2(i) end
  return s
end
jit.flush()
jit.off()
local wm2 = loop_mix2(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(loop_mix2(1000), wm2, "mixed float-k int-c")
ci2 = 5
H.eq(loop_mix2(1000), 1.5 * 1000 * 1001 / 2 + 5 * 1000,
     "mixed int-c mutation")
ci2 = 0.75
H.eq(loop_mix2(1000), 1.5 * 1000 * 1001 / 2 + 0.75 * 1000,
     "mixed int-c tag change")
ci2 = 3

-- Reversed operand order: c OP (x*k), including non-commutative SUB.
local function g_rev_add (x) return c + x * k end
local function g_rev_sub (x) return c - x * k end
local function g_rev_mul (x) return c * (x * k) end
local function loop_rev (f, n)
  local s = 0
  for i = 1, n do s = s + f(i) end
  return s
end
jit.flush()
jit.off()
local wra = loop_rev(g_rev_add, 1000)
local wrs = loop_rev(g_rev_sub, 1000)
local wrm = loop_rev(g_rev_mul, 1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_rev = jit.stats().ir_executed
H.eq(loop_rev(g_rev_add, 1000), wra, "reversed add")
H.eq(loop_rev(g_rev_sub, 1000), wrs, "reversed subtract")
H.eq(loop_rev(g_rev_mul, 1000), wrm, "reversed multiply")
H.check(jit.stats().ir_executed >= before_rev + 3,
        "reversed affine traces did not execute")
c = 5
H.eq(loop_rev(g_rev_sub, 1000), 5 * 1000 - 7 * 1000 * 1001 // 2,
     "reversed mutation")
c = 0.5
H.eq(loop_rev(g_rev_sub, 1000), 0.5 * 1000 - 7 * 1000 * 1001 // 2,
     "reversed tag change")
c = 3

-- Two-argument leaves with one captured upvalue: x*k + y and x + y*k.
local tk = 3
local function g2a (x, y) return x * tk + y end
local function g2b (x, y) return x + y * tk end
local function loop2a (n)
  local s = 0
  for i = 1, n do s = s + g2a(i, 2) end
  return s
end
local function loop2b (n)
  local s = 0
  for i = 1, n do s = s + g2b(i, 2) end
  return s
end
jit.flush()
jit.off()
local w2a, w2b = loop2a(1000), loop2b(1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_2arg = jit.stats().ir_executed
H.eq(loop2a(1000), w2a, "two-arg x*k+y")
H.eq(loop2b(1000), w2b, "two-arg x+y*k")
H.check(jit.stats().ir_executed >= before_2arg + 2,
        "two-arg upvalue traces did not execute")
tk = 5
H.eq(loop2a(1000), 5 * 1000 * 1001 // 2 + 2 * 1000,
     "two-arg upvalue mutation")
tk = 1.5
H.eq(loop2a(1000), 1.5 * 1000 * 1001 / 2 + 2 * 1000,
     "two-arg upvalue tag change")
tk = 3
collectgarbage("incremental")
local g2acc = 0
for _ = 1, 20 do
  g2acc = g2acc + loop2a(300)
  collectgarbage("step", 1)
end
H.eq(g2acc, 20 * (3 * 300 * 301 // 2 + 2 * 300),
     "two-arg upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

-- Two arguments and two upvalues: x*k OP y*c.
local tk2, tc2 = 7, 3
local function g22a (x, y) return x * tk2 + y * tc2 end
local function g22s (x, y) return x * tk2 - y * tc2 end
local function g22m (x, y) return x * tk2 * (y * tc2) end
local function loop22 (f, n)
  local s = 0
  for i = 1, n do s = s + f(i, 2) end
  return s
end
jit.flush()
jit.off()
local w22a = loop22(g22a, 1000)
local w22s = loop22(g22s, 1000)
local w22m = loop22(g22m, 1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_22 = jit.stats().ir_executed
H.eq(loop22(g22a, 1000), w22a, "two-arg two-upvalue add")
H.eq(loop22(g22s, 1000), w22s, "two-arg two-upvalue sub")
H.eq(loop22(g22m, 1000), w22m, "two-arg two-upvalue mul")
H.check(jit.stats().ir_executed >= before_22 + 3,
        "two-arg two-upvalue traces did not execute")
tc2 = 5
H.eq(loop22(g22a, 1000), 7 * 1000 * 1001 // 2 + 5 * 2 * 1000,
     "two-arg two-upvalue mutation")
tc2 = 0.5
H.eq(loop22(g22a, 1000), 7 * 1000 * 1001 / 2 + 0.5 * 2 * 1000,
     "two-arg two-upvalue tag change")
tc2 = 3
collectgarbage("incremental")
local acc22 = 0
for _ = 1, 20 do
  acc22 = acc22 + loop22(g22a, 300)
  collectgarbage("step", 1)
end
H.eq(acc22, 20 * (7 * 300 * 301 // 2 + 3 * 2 * 300),
     "two-arg two-upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

-- Shared single upvalue: x*k OP y*k reuses the same index twice.
local sk = 7
local function g_shared_add (x, y) return x * sk + y * sk end
local function g_shared_sub (x, y) return x * sk - y * sk end
local function g_shared_mul (x, y) return x * sk * (y * sk) end
local function loop_shared (f, n)
  local s = 0
  for i = 1, n do s = s + f(i, 2) end
  return s
end
jit.flush()
jit.off()
local wsa = loop_shared(g_shared_add, 1000)
local wss = loop_shared(g_shared_sub, 1000)
local wsm = loop_shared(g_shared_mul, 1000)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local before_shared = jit.stats().ir_executed
H.eq(loop_shared(g_shared_add, 1000), wsa, "shared add")
H.eq(loop_shared(g_shared_sub, 1000), wss, "shared sub")
H.eq(loop_shared(g_shared_mul, 1000), wsm, "shared mul")
H.check(jit.stats().ir_executed >= before_shared + 3,
        "shared-upvalue traces did not execute")
sk = 5
H.eq(loop_shared(g_shared_add, 1000), 5 * 1000 * 1001 // 2 + 5 * 2 * 1000,
     "shared upvalue mutation")
sk = 0.5
H.eq(loop_shared(g_shared_add, 1000), 0.5 * 1000 * 1001 / 2 + 0.5 * 2 * 1000,
     "shared upvalue tag change")
sk = 7
collectgarbage("incremental")
local shared_acc = 0
for _ = 1, 20 do
  shared_acc = shared_acc + loop_shared(g_shared_add, 300)
  collectgarbage("step", 1)
end
H.eq(shared_acc, 20 * (7 * 300 * 301 // 2 + 7 * 2 * 300),
     "shared-upvalue GC")
collectgarbage("generational")
collectgarbage("collect")

-- jit.flush() invalidates the installed trace; the loop recompiles and
-- still produces the reference result.
jit.flush()
jit.opt.start("ir=1", "hotloop=1")
jit.on()
H.eq(loop(fmul, 2000), 7 * 2000 * 2001 // 2, "recompile after flush")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/226_inline_upval_ir ok")
