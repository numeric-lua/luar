-- ffi/521_ffi_self_pointer.lua -- self-referential struct pointers.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
struct F521Node { int value; struct F521Node *next; };
]]

do
  local n = ffi.new("struct F521Node", {1})
  H.eq(n.value, 1, "node value")
  H.eq(n.next, nil, "node next null")
end

do
  local a = ffi.new("struct F521Node", {1})
  local b = ffi.new("struct F521Node", {2})
  a.next = b
  H.eq(a.next.value, 2, "linked value")
  H.eq(b.next, nil, "tail null")
end

do
  local a = ffi.new("struct F521Node", {1})
  local b = ffi.new("struct F521Node", {2})
  local c = ffi.new("struct F521Node", {3})
  a.next, b.next = b, c
  local sum, p = 0, a
  while p ~= nil do
    sum = sum + p.value
    p = p.next
  end
  H.eq(sum, 6, "linked traversal")
end

do
  local n = ffi.new("struct F521Node")
  H.eq(ffi.offsetof("struct F521Node", "next"), ffi.sizeof("int *"),
       "next offset")
end

do
  local n = ffi.new("struct F521Node", {9})
  n.next = nil
  H.eq(n.next, nil, "explicit null")
end

print("ffi/521_ffi_self_pointer ok")
