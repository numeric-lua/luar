-- diff-ffi/metatype_index.lua -- metatype __index tables and functions.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
struct counter { int value; };
]]
local methods = {
  get = function (self) return self.value end,
  bump = function (self, by)
    self.value = self.value + by
    return self.value
  end,
}
local counter = ffi.metatype("struct counter", { __index = methods })
local instance = counter()
print(n(instance:get()))
print(n(instance:bump(3)))
print(n(instance.value))

local fallback = ffi.metatype("struct counter", {
  __index = function (self, key)
    if key == "double" then return self.value * 2 end
    return nil
  end,
})
local other = fallback()
other.value = 7
print(n(other.double))
