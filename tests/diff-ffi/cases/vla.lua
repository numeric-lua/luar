-- diff-ffi/vla.lua -- variable-length arrays.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

local count = 5
local array = ffi.new("int[?]", count)
for i = 0, count - 1 do array[i] = i + 1 end
print(n(array[0]), n(array[count - 1]))
print(n(ffi.sizeof(array)))
print(n(ffi.sizeof("int[?]") >= 0 and 1 or 0))

local filled = ffi.new("int[?]", 3, { 7, 8, 9 })
print(n(filled[0]), n(filled[1]), n(filled[2]))

ffi.cdef[[
struct vla { int count; int data[?]; };
]]
local record = ffi.new("struct vla", 4)
record.count = 4
record.data[0] = 10
record.data[3] = 40
print(n(record.count), n(record.data[0]), n(record.data[3]))
print(n(ffi.sizeof(record)) >= 16 and 1 or 0)
