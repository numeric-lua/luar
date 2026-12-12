-- ffi/584_ffi_packed_callback_jit.lua -- packed callbacks in hot loops.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F584P { char c; int i; } __attribute__((packed));
]]

local p = ffi.new("struct F584P", {1, 2})
local f = ffi.callback("int (struct F584P)", function (v) return v.c + v.i end)

local function run (n)
  local s = 0
  for _ = 1, n do s = s + f(p) end
  return s
end

if jit and jit.status() == true then
  jit.flush()
  jit.opt.start("hotloop=1", "ir=1")
  jit.on()
end

do H.eq(run(1000), 3000, "hot loop") end

do
  if jit and jit.status() == true then
    jit.off()
  end
  H.eq(run(1000), 3000, "loop with jit off")
  if jit and jit.status() == false then
    jit.on()
  end
end

do H.eq(f(p), 3, "single call") end
do H.eq(run(10), 30, "small loop") end

do
  f:set(function (v) return v.i - v.c end)
  H.eq(run(100), 100, "updated hot loop")
end

print("ffi/584_ffi_packed_callback_jit ok")
