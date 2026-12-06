-- ffi/485_ffi_gc_c_finalizer.lua -- C function as ffi.gc finalizer.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void *malloc (size_t);
void free (void *);
]]

do
  local p = ffi.gc(ffi.C.malloc(16), ffi.C.free)
  H.check(p ~= nil, "malloc returned pointer")
  local s = ffi.cast("char *", p)
  s[0] = 65
  H.eq(s[0], 65, "write before free")
end

do
  local p = ffi.gc(ffi.C.malloc(8), ffi.C.free)
  H.eq(ffi.gc(p, ffi.C.free), p, "gc returns pointer")
end

do
  for _ = 1, 100 do
    local p = ffi.gc(ffi.C.malloc(8), ffi.C.free)
    ffi.cast("char *", p)[0] = 1
    p = nil
  end
  collectgarbage("collect")
  collectgarbage("collect")
end

do
  local p = ffi.gc(ffi.C.malloc(4), ffi.C.free)
  ffi.gc(p, nil)
  H.check(p ~= nil, "detached pointer alive")
  ffi.C.free(p)
  p = nil
  collectgarbage("collect")
end

do
  local p = ffi.gc(ffi.C.malloc(8), ffi.C.free)
  local held = p
  p = nil
  collectgarbage("collect")
  H.check(held ~= nil, "held pointer keeps allocation alive")
  held = nil
  collectgarbage("collect")
end

print("ffi/485_ffi_gc_c_finalizer ok")
