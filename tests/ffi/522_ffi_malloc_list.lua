-- ffi/522_ffi_malloc_list.lua -- heap-allocated linked list through FFI.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F522Node { int value; struct F522Node *next; };
void *malloc (size_t);
void free (void *);
]]

local size = ffi.sizeof("struct F522Node")

local function node (v)
  local p = ffi.cast("struct F522Node *", ffi.C.malloc(size))
  p.value, p.next = v, nil
  return p
end

do
  local a = node(1)
  H.eq(a.value, 1, "malloc node value")
  ffi.C.free(a)
end

do
  local a, b = node(1), node(2)
  a.next = b
  H.eq(a.next.value, 2, "linked heap value")
  ffi.C.free(b)
  ffi.C.free(a)
end

do
  local a, b, c = node(1), node(2), node(3)
  a.next, b.next = b, c
  local sum, p = 0, a
  while p ~= nil do
    sum = sum + p.value
    p = p.next
  end
  H.eq(sum, 6, "heap traversal")
  ffi.C.free(c)
  ffi.C.free(b)
  ffi.C.free(a)
end

do
  local a = node(9)
  H.eq(ffi.cast("void *", a) ~= nil, true, "malloc non-null")
  ffi.C.free(a)
end

do
  local a = node(4)
  a.next = nil
  H.eq(a.next, nil, "heap null tail")
  ffi.C.free(a)
end

print("ffi/522_ffi_malloc_list ok")
