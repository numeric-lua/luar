-- jit/225_tfor_cstep_ir.lua -- J4 roots a generic-for loop on OP_TFORLOOP
-- when its TFORCALL targets a function-valued iterator that is not one of
-- the bulk FFI iterators (string.gmatch's C closure, light C functions
-- like next/ipairsaux, or a plain Lua closure).  A TFORCSTEP helper
-- performs the exact TFORCALL (slot copies, luaD_call, result slots) plus
-- the TFORLOOP control test at the end of each native iteration, so the
-- loop stays native without modelling the call.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/225_tfor_cstep_ir: skipped (no native target)")
  return
end

local function count_words (str)
  local n = 0
  for w in string.gmatch(str, "%a+") do n = n + 1 end
  return n
end

local function sum_pairs (str)
  local n = 0
  for k, v in string.gmatch(str, "(%a+)=(%a+)") do n = n + 1 end
  return n
end

local function isum (t)
  local s = 0
  for i, v in ipairs(t) do s = s + v end
  return s
end

local function isum_i (t)
  local s = 0
  for i in ipairs(t) do s = s + i end
  return s
end

-- next is a light C function: the explicit iterator-triple form exercises
-- the ttislcf arm of the helper (gmatch builds a C closure per call).
local function count_next (tab)
  local n = 0
  for k, v in next, tab, nil do n = n + 1 end
  return n
end

-- A Lua-closure iterator also roots a TFORCSTEP trace: the helper runs
-- the callee through the same luaD_call the interpreter would use, so the
-- loop stays native around the (interpreted) iterator call.
local function lua_iter (lim)
  local i = 0
  return function ()
    if i >= lim then return nil end
    i = i + 1
    return i
  end
end
local function sum_lua (lim)
  local s = 0
  for v in lua_iter(lim) do s = s + v end
  return s
end

-- A Lua iterator that raises mid-loop: the error must surface with the
-- same message whether or not the trace is installed.
local function lua_iter_err (lim)
  local i = 0
  return function ()
    if i >= lim then return nil end
    i = i + 1
    if i == 3 then error("iter boom", 0) end
    return i
  end
end
local function sum_lua_err (lim)
  local s = 0
  for v in lua_iter_err(lim) do s = s + v end
  return s
end

local t = {}
local words = ("lorem ipsum dolor sit amet "):rep(200)  -- 1200 words
local pairs_str = ("aa=bb cc=dd "):rep(150)
for i = 1, 997 do t[i] = i * 2 - 7 end

-- Reference results without any native code.
jit.flush()
jit.off()
local want_words = count_words(words)
local want_pairs = sum_pairs(pairs_str)
local want_isum = isum(t)
local want_isum_i = isum_i(t)
local want_next = count_next(t)
local want_zero = count_words("123 ... ---")
local want_lua = sum_lua(500)

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

H.eq(count_words(words), want_words, "gmatch count")
H.eq(sum_pairs(pairs_str), want_pairs, "gmatch captures")
H.eq(isum(t), want_isum, "ipairs sum")
H.eq(isum_i(t), want_isum_i, "ipairs index-only")
H.eq(count_next(t), want_next, "next triple")
H.eq(count_words("123 ... ---"), want_zero, "zero iterations")
H.eq(sum_lua(500), want_lua, "lua iterator traces natively")

local st = jit.stats()
H.check(st.ir_compiled >= 6, "no TFORCSTEP trace compiled")
H.check(st.ir_executed >= 6, "no TFORCSTEP trace ran")
H.check(st.ir_aborts == 0, "unexpected IR abort")

-- Error inside a Lua iterator mid-loop: same status and message.
jit.flush()
jit.off()
local ok_ref, err_ref = pcall(sum_lua_err, 500)
jit.flush()
jit.opt.start("ir=1", "hotloop=1")
jit.on()
local ok_jit, err_jit = pcall(sum_lua_err, 500)
H.check(ok_ref == ok_jit, "lua iterator error status differs")
H.check(err_ref == err_jit,
        "lua iterator error message differs: " .. tostring(err_jit) ..
        " vs " .. tostring(err_ref))

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

-- Fresh iterator closures on every call: the helper re-validates the slot
-- per step, so repeated calls keep using the installed trace.
H.eq(count_words(words), want_words, "repeat call reuses trace")
H.eq(isum(t), want_isum, "repeat ipairs call")

-- A mid-loop element type change: the body guard on the value slot exits
-- to the interpreter, which finishes the loop with exact semantics.
local mixed = {}
for i = 1, 600 do mixed[i] = i end
mixed[601] = 0.5
for i = 602, 997 do mixed[i] = i end
local function sum_mixed (tab)
  local s = 0
  for i, v in ipairs(tab) do s = s + v end
  return s
end
jit.flush()
jit.off()
local want_mixed = sum_mixed(mixed)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
H.eq(sum_mixed(mixed), want_mixed, "mixed int/float elements")
H.check(math.type(sum_mixed(mixed)) == math.type(want_mixed),
        "mixed result type")

-- A value the body cannot handle raises the interpreter's exact error.
local bad = {1, 2, 3, true, 5}
local function sum_bad (tab)
  local s = 0
  for i, v in ipairs(tab) do s = s + v end
  return s
end
jit.flush()
jit.off()
local ok_ref, err_ref = pcall(sum_bad, bad)
jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()
local ok_jit, err_jit = pcall(sum_bad, bad)
H.check(ok_ref == ok_jit, "error status differs")
H.check(err_ref == err_jit,
        "error message differs: " .. tostring(err_jit) ..
        " vs " .. tostring(err_ref))

-- A Lua iterator whose call grows the Lua stack (nested frames) and one
-- that yields across the generic-for: both must behave exactly as under
-- the interpreter, because the helper uses the same luaD_call.
local function deep_iter (lim)
  local i = 0
  local function bump (x) return x + 1 end   -- nested call per element
  return function ()
    if i >= lim then return nil end
    i = bump(i)
    return i
  end
end
local function sum_deep (lim)
  local s = 0
  for v in deep_iter(lim) do s = s + v end
  return s
end

local function yielder ()
  local co
  local function it ()
    coroutine.yield(1)
    return nil
  end
  co = coroutine.create(function ()
    local n = 0
    for v in it do n = n + v end
    return n
  end)
  local _, first = coroutine.resume(co)
  local _, final = coroutine.resume(co)
  return first, final
end

jit.flush()
jit.off()
local want_deep = sum_deep(500)
local y1_ref, y2_ref = yielder()
jit.flush()
jit.opt.start("ir=1", "hotloop=1")
jit.on()
H.eq(sum_deep(500), want_deep, "stack-growing iterator")
local y1, y2 = yielder()
H.eq(y1, y1_ref, "yield first result")
H.eq(y2, y2_ref, "yield final result")

-- GC pressure around the iterator call: gmatch allocates a string per
-- element, so the helper runs inside real collection work.
collectgarbage("incremental")
local acc = 0
for round = 1, 30 do
  acc = acc + count_words(words)
  collectgarbage("step", 1)
end
H.eq(acc, want_words * 30, "gc-stressed gmatch count")
collectgarbage("generational")
collectgarbage("collect")

-- jit.flush() invalidates the installed trace; the loop recompiles and
-- still produces the reference result.
jit.flush()
jit.opt.start("ir=1", "hotloop=1")
jit.on()
H.eq(count_words(words), want_words, "recompile after flush")

jit.flush()
jit.opt.start("hotloop=56", "hotexit=10", "ir=0")
jit.on()
print("jit/225_tfor_cstep_ir ok")
