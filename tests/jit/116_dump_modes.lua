-- jit/116_dump_modes.lua -- jit.dump accepts mode strings.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/116_dump_modes: skipped (no native target)")
  return
end

do H.eq(pcall(jit.dump), true, "no argument") end
do H.eq(pcall(jit.dump, "t"), true, "trace mode") end
do H.eq(pcall(jit.dump, "i"), true, "IR mode") end
do H.eq(pcall(jit.dump, "ti"), true, "trace+IR mode") end
do H.eq(pcall(jit.dump, "x"), true, "unknown flags ignored") end

print("jit/116_dump_modes ok")
