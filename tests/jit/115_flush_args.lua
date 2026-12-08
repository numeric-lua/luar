-- jit/115_flush_args.lua -- jit.flush numeric/function argument forms.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/115_flush_args: skipped (no native target)")
  return
end

do H.eq(pcall(jit.flush, 0), true, "flush zero") end
do H.eq(pcall(jit.flush, 1), true, "flush one") end
do H.eq(pcall(jit.flush, -1), true, "flush negative") end

do
  H.raises(function () jit.flush("x") end, "number or function expected")
end

do
  H.eq(pcall(jit.flush, function () end), true, "flush function")
  local function sum (n)
    local s = 0
    for i = 1, n do s = s + i end
    return s
  end
  H.eq(sum(1000), 500500, "loop after flush arguments")
end

print("jit/115_flush_args ok")
