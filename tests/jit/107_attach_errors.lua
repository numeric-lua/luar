-- jit/107_attach_errors.lua -- flush callback arguments and error behavior.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/107_attach_errors: skipped (no native target)")
  return
end

do
  local nargs
  jit.attach(function (...) nargs = select("#", ...) end, "flush")
  jit.flush()
  H.eq(nargs, 2, "flush callback arity")
end

do
  jit.attach(function () error("boom107") end, "flush")
  local ok = pcall(jit.flush)
  H.eq(ok, true, "callback error does not escape flush")
end

do
  jit.attach(nil, "flush")
  H.eq(pcall(jit.flush), true, "flush after callback error")
end

do
  local count = 0
  jit.attach(function () count = count + 1 end, "flush")
  jit.attach(function () count = count + 10 end, "flush")
  jit.flush()
  H.eq(count, 10, "second callback replaces first")
end

do
  jit.attach(nil, "flush")
  local ok = pcall(jit.flush)
  H.eq(ok, true, "detached flush")
end

print("jit/107_attach_errors ok")
