-- jit/108_attach_args.lua -- flush callback event arguments.
local H = dofile("tests/helpers.lua")

if jit.status() ~= true then
  print("jit/108_attach_args: skipped (no native target)")
  return
end

local seen, count, extra

do
  jit.attach(function (...)
    count = select("#", ...)
    seen, extra = ...
  end, "flush")
  jit.flush()
  H.eq(seen, "flush", "event name")
  H.eq(extra, nil, "no trace number")
  H.eq(count, 2, "two arguments")
end

do
  seen, extra, count = nil, nil, nil
  jit.flush()
  H.eq(seen, "flush", "second event name")
  H.eq(count, 2, "second arity")
end

do
  jit.attach(nil, "flush")
  seen, count = nil, nil
  jit.flush()
  H.eq(seen, nil, "detached callback")
end

do
  jit.attach(function (...) count = select("#", ...) end, "flush")
  jit.flush()
  H.eq(count, 2, "reattached arity")
end

do
  jit.attach(nil, "flush")
  H.eq(pcall(jit.flush), true, "flush after detach")
end

print("jit/108_attach_args ok")
