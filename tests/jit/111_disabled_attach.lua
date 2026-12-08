-- jit/111_disabled_attach.lua -- flush callbacks in a JIT=0 build.
local H = dofile("tests/helpers.lua")

if jit.status() == true then
  print("jit/111_disabled_attach: skipped (native target available)")
  return
end

local n = 0

do
  H.eq(pcall(jit.attach, function () n = n + 1 end, "flush"), true,
       "attach accepted")
end

do
  jit.flush()
  H.eq(n, 1, "flush callback in disabled build")
end

do
  jit.attach(nil, "flush")
  jit.flush()
  H.eq(n, 1, "detach")
end

do
  H.raises(function () jit.attach(function () end, "bogus") end,
           "unknown event")
end

do
  H.eq(pcall(jit.flush), true, "flush after errors")
end

print("jit/111_disabled_attach ok")
