-- jit/104_status_info.lua -- jit identity fields and on/off status.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/104_status_info: skipped (no native target)")
  return
end

do
  H.eq(type(jit.os), "string", "os type")
  H.check(#jit.os > 0, "os nonempty")
end

do
  H.eq(jit.arch, "x64", "arch")
end

do
  H.check(tostring(jit.version):find("Luar", 1, true) ~= nil, "version")
end

do
  local on, target = jit.status()
  H.eq(on, true, "status on")
  H.eq(target, "x64", "status target")
end

do
  jit.off()
  H.eq(jit.status(), false, "status off")
  jit.on()
  H.eq(jit.status(), true, "status back on")
end

print("jit/104_status_info ok")
