-- jit/227_j4_ffi_trace_calls.lua -- J4 scalar C-call fast paths.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/227_j4_ffi_trace_calls: skipped (no native target)")
  return
end
local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("jit/227_j4_ffi_trace_calls: skipped (FFI unavailable)")
  return
end

ffi.cdef[[
int abs (int);
int getpid (void);
double sqrt (double);
double pow (double, double);
]]

jit.flush()
jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
jit.on()

local function loadf (src)
  return assert(load("local C = ...; " .. src, "=j4ffi"))(ffi.C)
end

local f0 = loadf([[
  return function (n)
    local s = 0
    for _ = 1, n do s = s + C.getpid() end
    return s
  end
]])
local p0 = ffi.C.getpid()
H.eq(f0(100), p0 * 100, "zero-arg C call loop")

local f1 = loadf([[
  return function (n)
    local s = 0
    for i = 1, n do s = s + C.abs(-i) end
    return s
  end
]])
H.eq(f1(10), 55, "one-int C call loop")

local f2 = loadf([[
  return function (n)
    local s = 0.0
    for i = 1, n do s = s + C.sqrt(i) end
    return s
  end
]])
local want = 0.0
for i = 1, 10 do want = want + ffi.C.sqrt(i) end
H.eq(f2(10), want, "one-double C call loop")

local f3 = loadf([[
  return function (n)
    local s = 0.0
    for i = 1, n do s = s + C.pow(2, i) end
    return s
  end
]])
H.eq(f3(10), 2046.0, "two-double C call loop")

local f4 = loadf([[
  return function (a, n)
    local s = 0
    for i = 0, n - 1 do s = s + C.abs(a[i]) end
    return s
  end
]])
local arr = ffi.new("int[5]", {-1, 2, -3, 4, -5})
H.eq(f4(arr, 5), 15, "mixed array/call loop")

jit.flush()
jit.opt.start("ir=0", "hotloop=56", "hotexit=10", "table=1", "tint=1")
jit.on()
print("jit/227_j4_ffi_trace_calls ok")
