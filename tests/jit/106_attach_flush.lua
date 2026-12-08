-- jit/106_attach_flush.lua -- jit.attach("flush") callbacks.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/106_attach_flush: skipped (no native target)")
  return
end

local n = 0
local function on_flush () n = n + 1 end

do
  jit.attach(on_flush, "flush")
  jit.flush()
  H.eq(n, 1, "flush callback")
end

do
  jit.flush()
  H.eq(n, 2, "second flush callback")
end

do
  jit.attach(nil, "flush")
  jit.flush()
  H.eq(n, 2, "detached callback")
end

do
  H.raises(function () jit.attach(on_flush, "bogus") end, "unknown event")
end

do
  jit.attach(on_flush, "flush")
  jit.flush()
  H.eq(n, 3, "reattached callback")
  jit.attach(nil, "flush")
end

print("jit/106_attach_flush ok")
