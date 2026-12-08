-- jit/109_attach_types.lua -- jit.attach argument validation.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/109_attach_types: skipped (no native target)")
  return
end

do
  H.raises(function () jit.attach(5, "flush") end, "function expected")
end

do
  H.raises(function () jit.attach("x", "flush") end, "function expected")
end

do
  H.eq(pcall(jit.attach, nil, nil), true, "nil event detaches")
end

do
  H.raises(function () jit.attach(function () end, nil) end, "string expected")
end

do
  local n = 0
  jit.attach(function () n = n + 1 end, "flush")
  jit.flush()
  H.eq(n, 1, "attach after type errors")
  jit.attach(nil, "flush")
end

print("jit/109_attach_types ok")
